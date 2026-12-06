## Zoom into Sai GENERAL loss ply: neighbors, escapes, who moved last
extends SceneTree

const CASES: Array = [
	{"id": "G1", "seed": 39200, "a_red": true, "a": "easy", "b": "sai", "loss_ply": 281},
	{"id": "G2", "seed": 39297, "a_red": false, "a": "easy", "b": "sai", "loss_ply": 81},
	{"id": "G3", "seed": 40000, "a_red": true, "a": "mid", "b": "sai", "loss_ply": 66},
	{"id": "G4", "seed": 40897, "a_red": false, "a": "sai", "b": "diff1", "loss_ply": 49},
]

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("DUMP_GEN_LOSS_DETAIL_BEGIN")
	for c in CASES:
		_one(c)
	print("DUMP_GEN_LOSS_DETAIL_OK")
	quit(0)

func _one(c: Dictionary) -> void:
	var seed_g: int = int(c["seed"])
	var a_is_red: bool = bool(c["a_red"])
	var a_id: String = str(c["a"])
	var b_id: String = str(c["b"])
	var target_ply: int = int(c["loss_ply"])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_g
	var rules := MangqiMatchRules.new()
	rules.start_new_match(rng)
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = seed_g + 11
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = seed_g + 22
	var ai_a = _make_ai(a_id, rng_a)
	var ai_b = _make_ai(b_id, rng_b)
	var red_id: String = a_id if a_is_red else b_id
	var black_id: String = b_id if a_is_red else a_id
	var red_ai = ai_a if a_is_red else ai_b
	var black_ai = ai_b if a_is_red else ai_a
	var sai_side: MangqiPiece.ColorSide = MangqiPiece.ColorSide.RED if red_id == "sai" else MangqiPiece.ColorSide.BLACK
	var last_move: MangqiMove = null
	var guard := 0

	var open_legal: Array = rules.get_legal_moves()
	var open: MangqiMove = open_legal[rng.randi_range(0, open_legal.size() - 1)]
	rules.try_play_move(open)
	last_move = MangqiMove.new(open.from_x, open.from_y, open.to_x, open.to_y, open.is_flip, open.is_capture)
	guard = 1
	if open.is_flip:
		var revealed: MangqiPiece = rules.board.get_piece(open.from_x, open.from_y)
		if revealed != null:
			if int(revealed.color) == int(MangqiPiece.ColorSide.RED) and red_id == "sai":
				(red_ai as MangqiSaiAi).moves_made = 1
			elif int(revealed.color) == int(MangqiPiece.ColorSide.BLACK) and black_id == "sai":
				(black_ai as MangqiSaiAi).moves_made = 1
			elif red_id == "mid" and int(revealed.color) == int(MangqiPiece.ColorSide.RED):
				(red_ai as MangqiMidAi).moves_made = 1
			elif black_id == "mid" and int(revealed.color) == int(MangqiPiece.ColorSide.BLACK):
				(black_ai as MangqiMidAi).moves_made = 1
			elif red_id.begins_with("diff") and red_ai is MangqiScaledAi and int(revealed.color) == int(MangqiPiece.ColorSide.RED):
				(red_ai as MangqiScaledAi).moves_made = 1
			elif black_id.begins_with("diff") and black_ai is MangqiScaledAi and int(revealed.color) == int(MangqiPiece.ColorSide.BLACK):
				(black_ai as MangqiScaledAi).moves_made = 1

	var prev_sai_note := ""
	while rules.get_outcome() == MangqiWinCondition.Outcome.NONE and guard < 400:
		var side: MangqiPiece.ColorSide = rules.side_to_move
		var legal: Array = rules.get_legal_moves()
		if legal.is_empty():
			break
		var is_red_turn: bool = (side == MangqiPiece.ColorSide.RED)
		var cur_id: String = red_id if is_red_turn else black_id
		var cur_ai = red_ai if is_red_turn else black_ai
		if cur_id == "sai":
			(cur_ai as MangqiSaiAi).last_opp_move = last_move
		var move: MangqiMove = _choose(cur_ai, cur_id, rules.board, side, rules.chase_delay)
		if move == null:
			break
		if not _move_in(legal, move):
			var alt: MangqiMove = null
			for m in legal:
				if m.from_x == move.from_x and m.from_y == move.from_y \
						and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
					alt = m
					break
			move = alt if alt != null else legal[rng.randi_range(0, legal.size() - 1)]

		# Before the killing ply: describe Sai gen threats
		if guard + 1 == target_ply:
			var gx := -1
			var gy := -1
			for x in MangqiBoard.WIDTH:
				for y in MangqiBoard.HEIGHT:
					var p: MangqiPiece = rules.board.get_piece(x, y)
					if p != null and p.is_on_board and p.color == sai_side and p.type == MangqiPiece.Type.GENERAL:
						gx = x
						gy = y
			print("---- %s seed=%d loss_ply=%d killer=%s ----" % [c["id"], seed_g, target_ply, cur_id])
			print("SAI_GEN_CELL %d,%d revealed=%s" % [gx, gy, str(rules.board.get_piece(gx, gy).is_revealed if gx >= 0 else false)])
			print("PREV_SAI_MOVE %s" % prev_sai_note)
			print("KILL_MOVE from=%d,%d to=%d,%d flip=%s cap=%s" % [move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture])
			var killer: MangqiPiece = rules.board.get_piece(move.from_x, move.from_y)
			var victim: MangqiPiece = rules.board.get_piece(move.to_x, move.to_y)
			print("KILLER %s%s @%d,%d  VICTIM %s%s @%d,%d" % [
				("暗" if killer != null and not killer.is_revealed else ""), MangqiPiece.TYPE_NAMES.get(killer.type, "?") if killer else "?",
				move.from_x, move.from_y,
				("暗" if victim != null and not victim.is_revealed else ""), MangqiPiece.TYPE_NAMES.get(victim.type, "?") if victim else "?",
				move.to_x, move.to_y
			])
			# Neighbors of Sai gen
			if gx >= 0:
				var dirs: Array = [[1,0],[-1,0],[0,1],[0,-1]]
				for d in dirs:
					var nx: int = gx + int(d[0])
					var ny: int = gy + int(d[1])
					if nx < 0 or ny < 0 or nx >= MangqiBoard.WIDTH or ny >= MangqiBoard.HEIGHT:
						continue
					var np: MangqiPiece = rules.board.get_piece(nx, ny)
					if np == null:
						print("  neigh %d,%d EMPTY" % [nx, ny])
					else:
						print("  neigh %d,%d %s%s%s" % [nx, ny,
							("紅" if np.color == MangqiPiece.ColorSide.RED else "黑"),
							("暗" if not np.is_revealed else ""),
							MangqiPiece.TYPE_NAMES.get(np.type, "?")])
			# Could Sai have escaped last turn? Look at legal escapes from gen on previous Sai turn — approximate: count safe quiet moves from gen now (already too late)
			var threat_soldiers := 0
			var adj_enemy := 0
			if gx >= 0:
				for d2 in [[1,0],[-1,0],[0,1],[0,-1]]:
					var nx2: int = gx + int(d2[0])
					var ny2: int = gy + int(d2[1])
					if nx2 < 0 or ny2 < 0 or nx2 >= MangqiBoard.WIDTH or ny2 >= MangqiBoard.HEIGHT:
						continue
					var np2: MangqiPiece = rules.board.get_piece(nx2, ny2)
					if np2 != null and np2.is_on_board and np2.color != sai_side:
						adj_enemy += 1
						if np2.is_revealed and np2.type == MangqiPiece.Type.SOLDIER:
							threat_soldiers += 1
			print("THREAT adj_enemy=%d adj_revealed_soldiers=%d mat_lead=%d maj_lead=%d" % [
				adj_enemy, threat_soldiers,
				rules.board.count_pieces(sai_side) - rules.board.count_pieces(
					MangqiPiece.ColorSide.BLACK if sai_side == MangqiPiece.ColorSide.RED else MangqiPiece.ColorSide.RED
				),
				MangqiScaledAi.major_lead(rules.board, sai_side)
			])
			# Did killer just move adjacent, or was already adjacent (Sai failed to leave)?
			var killer_was_adj := (absi(move.from_x - (gx if gx>=0 else move.to_x)) + absi(move.from_y - (gy if gy>=0 else move.to_y)) == 1)
			print("KILLER_ALREADY_ADJACENT_BEFORE_MOVE=%s (from is adj to gen cell)" % str(killer_was_adj))
			break

		# Track last Sai move description
		if cur_id == "sai":
			var mm: MangqiPiece = rules.board.get_piece(move.from_x, move.from_y)
			var mt := "?"
			if mm != null:
				mt = str(MangqiPiece.TYPE_NAMES.get(mm.type, "?"))
			prev_sai_note = "ply=%d %s%s %d,%d->%d,%d flip=%s cap=%s handoff=%s" % [
				guard + 1, mt, ("暗" if mm != null and not mm.is_revealed else ""),
				move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture,
				str((cur_ai as MangqiSaiAi).last_handoff_diff5)
			]

		if not rules.try_play_move(move):
			break
		last_move = MangqiMove.new(move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture)
		guard += 1
		var rl: int = rules.board.count_pieces(MangqiPiece.ColorSide.RED)
		var bl: int = rules.board.count_pieces(MangqiPiece.ColorSide.BLACK)
		# force draw same as RR
		# skip for this probe

func _make_ai(tier_id: String, rng: RandomNumberGenerator):
	match tier_id:
		"easy":
			return MangqiEasyAi.new(rng)
		"mid":
			return MangqiMidAi.new(rng)
		"sai":
			var sai := MangqiSaiAi.new(rng)
			sai.reset_script()
			return sai
		"diff1":
			return MangqiScaledAi.new(rng, 1)
		_:
			return MangqiEasyAi.new(rng)

func _choose(ai, tier_id: String, board: MangqiBoard, side: MangqiPiece.ColorSide, chase: MangqiChaseDelay) -> MangqiMove:
	if tier_id in ["sai", "doubao", "gemini"]:
		return ai.choose_move(board, side, chase)
	return ai.choose_move(board, side)

func _move_in(legal: Array, move: MangqiMove) -> bool:
	for m in legal:
		if m.from_x == move.from_x and m.from_y == move.from_y \
				and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
			return true
	return false
