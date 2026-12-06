## RR V9 Sai 1和+3超時：追蹤丟將手數、開局/handoff、子力轉劣原因
## seeds: 39200 / 39297 / 40000 / 40897
extends SceneTree

const MAX_PLIES: int = 400
const OUT_PATH := "/workspace/mangqi-godot/Docs/dump_rr_v9_sai_disadv_why.txt"

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("DUMP_RR_V9_SAI_DISADV_WHY")
	_replay(lines, "G1", "GPT紅 vs Sai黑 和", 39200, true, "easy", "sai", "draw", 342, 3, 3, 0)
	_replay(lines, "G2", "Sai紅 vs GPT黑 超時", 39297, false, "easy", "sai", "timeout", 400, 2, 4, 0)
	_replay(lines, "G3", "Grok紅 vs Sai黑 超時", 40000, true, "mid", "sai", "timeout", 400, 8, 3, 7)
	_replay(lines, "G4", "難1紅 vs Sai黑 超時", 40897, false, "sai", "diff1", "timeout", 400, 9, 15, 6)
	lines.append("DUMP_RR_V9_SAI_DISADV_WHY_OK")
	var body := "\n".join(lines) + "\n"
	var f := FileAccess.open(OUT_PATH, FileAccess.WRITE)
	if f:
		f.store_string(body)
		f.close()
		print("WROTE ", OUT_PATH)
	print(body)
	quit(0)

func _replay(lines: PackedStringArray, gid: String, title: String, seed_g: int, a_is_red: bool,
		a_id: String, b_id: String, expect_winner: String, expect_plies: int,
		expect_red_left: int, expect_black_left: int, expect_dark: int) -> void:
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
	var opp_side: MangqiPiece.ColorSide = MangqiPiece.ColorSide.BLACK if sai_side == MangqiPiece.ColorSide.RED else MangqiPiece.ColorSide.RED
	var opp_id: String = black_id if red_id == "sai" else red_id

	var flips := 0
	var caps := 0
	var quiets := 0
	var guard := 0
	var end_reason := "timeout"
	var noncap_streak := 0
	var last_move: MangqiMove = null
	var draw_detail := ""

	# Tracking
	var sai_gen_alive := true
	var opp_gen_alive := true
	var sai_gen_lost_ply := -1
	var opp_gen_lost_ply := -1
	var sai_gen_loss_note := ""
	var opp_gen_loss_note := ""
	var first_mat_neg_ply := -1
	var first_major_neg_ply := -1
	var handoff_ply := -1
	var sai_moves_at_handoff := -1
	var open_sai_flips := 0
	var open_sai_own_flips := 0
	var open_sai_opp_flips := 0
	var open_sai_caps := 0
	var post_sai_flips := 0
	var post_sai_own_flips := 0
	var post_sai_opp_flips := 0
	var post_sai_caps := 0
	var sai_gen_trades_by_sai := 0
	var events: Array = []  # short event strings
	var snap_open := ""
	var snap_handoff := ""
	var snap_sai_gen_lost := ""
	var snap_opp_gen_lost := ""
	var snap_end := ""

	var open_legal: Array = rules.get_legal_moves()
	var open: MangqiMove = open_legal[rng.randi_range(0, open_legal.size() - 1)]
	rules.try_play_move(open)
	last_move = MangqiMove.new(open.from_x, open.from_y, open.to_x, open.to_y, open.is_flip, open.is_capture)
	flips += 1
	guard = 1
	if open.is_flip:
		var revealed: MangqiPiece = rules.board.get_piece(open.from_x, open.from_y)
		if revealed != null:
			if int(revealed.color) == int(MangqiPiece.ColorSide.RED):
				if red_id == "sai":
					(red_ai as MangqiSaiAi).moves_made = 1
				elif red_id == "mid":
					(red_ai as MangqiMidAi).moves_made = 1
				elif red_id.begins_with("diff") and red_ai is MangqiScaledAi:
					(red_ai as MangqiScaledAi).moves_made = 1
			elif int(revealed.color) == int(MangqiPiece.ColorSide.BLACK):
				if black_id == "sai":
					(black_ai as MangqiSaiAi).moves_made = 1
				elif black_id == "mid":
					(black_ai as MangqiMidAi).moves_made = 1
				elif black_id.begins_with("diff") and black_ai is MangqiScaledAi:
					(black_ai as MangqiScaledAi).moves_made = 1

	snap_open = _snap(rules.board, sai_side, opp_side)

	while rules.get_outcome() == MangqiWinCondition.Outcome.NONE and guard < MAX_PLIES:
		var side: MangqiPiece.ColorSide = rules.side_to_move
		var legal: Array = rules.get_legal_moves()
		if legal.is_empty():
			end_reason = "no_move"
			break
		var is_red_turn: bool = (side == MangqiPiece.ColorSide.RED)
		var cur_id: String = red_id if is_red_turn else black_id
		var cur_ai = red_ai if is_red_turn else black_ai
		var sai_moves_before := -1
		var was_handoff := false
		if cur_id == "sai":
			(cur_ai as MangqiSaiAi).last_opp_move = last_move
			sai_moves_before = (cur_ai as MangqiSaiAi).moves_made

		# Pre-move: capture target identity (omni view)
		var pre_mover: MangqiPiece = null
		var pre_target: MangqiPiece = null
		var move: MangqiMove = _choose(cur_ai, cur_id, rules.board, side, rules.chase_delay)
		if cur_id == "sai":
			was_handoff = (cur_ai as MangqiSaiAi).last_handoff_diff5
			if was_handoff and handoff_ply < 0:
				handoff_ply = guard + 1  # this ply about to play
				sai_moves_at_handoff = sai_moves_before
				snap_handoff = _snap(rules.board, sai_side, opp_side)
				events.append("HANDOFF ply=%d sai_moves_before=%d %s" % [handoff_ply, sai_moves_before, snap_handoff])
		if move == null:
			end_reason = "no_move"
			break
		if not _move_in(legal, move):
			var alt: MangqiMove = null
			for m in legal:
				if m.from_x == move.from_x and m.from_y == move.from_y \
						and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
					alt = m
					break
			move = alt if alt != null else legal[rng.randi_range(0, legal.size() - 1)]

		pre_mover = rules.board.get_piece(move.from_x, move.from_y)
		if not move.is_flip:
			pre_target = rules.board.get_piece(move.to_x, move.to_y)

		var cap_note := ""
		if move.is_capture and pre_target != null and pre_mover != null:
			cap_note = "%s%s%s吃%s%s%s" % [
				_side_ch(pre_mover.color), _face(pre_mover), _tn(pre_mover.type),
				_side_ch(pre_target.color), _face(pre_target), _tn(pre_target.type)
			]
			# Detect gen losses about to happen
			if pre_target.type == MangqiPiece.Type.GENERAL:
				var victim_is_sai: bool = (pre_target.color == sai_side)
				var attacker_is_sai: bool = (pre_mover.color == sai_side)
				var mutual := (pre_mover.type == MangqiPiece.Type.GENERAL)
				var phase := "OPEN" if (cur_id != "sai" or not was_handoff) and (cur_id != "sai" or sai_moves_before < 10) else "HAND"
				if cur_id == "sai" and was_handoff:
					phase = "HAND"
				elif cur_id == "sai":
					phase = "OPEN"
				else:
					phase = "OPP"
				var lead_before := _mat(rules.board, sai_side) - _mat(rules.board, opp_side)
				var maj_before := MangqiScaledAi.major_lead(rules.board, sai_side)
				var detail := "ply=%d %s %s lead=%d maj=%d phase=%s handoff=%s sai_moves=%d" % [
					guard + 1, cur_id, cap_note, lead_before, maj_before, phase, str(was_handoff), sai_moves_before
				]
				if victim_is_sai and sai_gen_alive:
					sai_gen_alive = false
					sai_gen_lost_ply = guard + 1
					sai_gen_loss_note = detail + (" MUTUAL_GEN" if mutual else " LOST_TO_%s" % _tn(pre_mover.type))
					if attacker_is_sai:
						sai_gen_loss_note += " (Sai ate own?!)"
					if mutual and attacker_is_sai == false:
						# opp gen eats sai gen
						pass
					if mutual and pre_mover.color == sai_side:
						sai_gen_trades_by_sai += 1
						sai_gen_loss_note += " SAI_INITIATED_GEN_TRADE"
					snap_sai_gen_lost = _snap(rules.board, sai_side, opp_side) + " BEFORE_CAP"
					events.append("SAI_GEN_LOST " + sai_gen_loss_note)
				if pre_target.color == opp_side and opp_gen_alive:
					opp_gen_alive = false
					opp_gen_lost_ply = guard + 1
					opp_gen_loss_note = detail + (" MUTUAL_GEN" if mutual else " KILLED_BY_%s" % _tn(pre_mover.type))
					if mutual and pre_mover.color == sai_side:
						sai_gen_trades_by_sai += 1
						opp_gen_loss_note += " SAI_INITIATED_GEN_TRADE"
					snap_opp_gen_lost = _snap(rules.board, sai_side, opp_side) + " BEFORE_CAP"
					events.append("OPP_GEN_LOST " + opp_gen_loss_note)

		if not rules.try_play_move(move):
			end_reason = "apply_fail"
			break
		last_move = MangqiMove.new(move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture)

		# Flip tracking for Sai
		if cur_id == "sai":
			var after_hand := was_handoff or (sai_moves_before >= 10)
			if move.is_flip:
				var flipped: MangqiPiece = rules.board.get_piece(move.from_x, move.from_y)
				var own_f := flipped != null and flipped.color == sai_side
				if after_hand:
					post_sai_flips += 1
					if own_f:
						post_sai_own_flips += 1
					else:
						post_sai_opp_flips += 1
				else:
					open_sai_flips += 1
					if own_f:
						open_sai_own_flips += 1
					else:
						open_sai_opp_flips += 1
			elif move.is_capture:
				if after_hand:
					post_sai_caps += 1
				else:
					open_sai_caps += 1

		if move.is_flip:
			flips += 1
			noncap_streak += 1
		elif move.is_capture:
			caps += 1
			noncap_streak = 0
			if cap_note != "" and (pre_target != null and (pre_target.type == MangqiPiece.Type.GENERAL or pre_mover.type == MangqiPiece.Type.GENERAL or pre_target.type == MangqiPiece.Type.CHARIOT and pre_mover.type == MangqiPiece.Type.CHARIOT)):
				events.append("CAP ply=%d %s %s" % [guard + 1, cur_id, cap_note])
		else:
			quiets += 1
			noncap_streak += 1
		guard += 1

		# Material / major turn negative for Sai
		var mat_lead := _mat(rules.board, sai_side) - _mat(rules.board, opp_side)
		var maj_lead := MangqiScaledAi.major_lead(rules.board, sai_side)
		if first_mat_neg_ply < 0 and mat_lead < 0:
			first_mat_neg_ply = guard
			events.append("MAT_NEG ply=%d lead=%d maj=%d sai_gen=%s opp_gen=%s %s" % [
				guard, mat_lead, maj_lead, str(_has_gen(rules.board, sai_side)), str(_has_gen(rules.board, opp_side)), _snap(rules.board, sai_side, opp_side)
			])
		if first_major_neg_ply < 0 and maj_lead < 0:
			first_major_neg_ply = guard
			events.append("MAJ_NEG ply=%d lead=%d maj=%d %s" % [guard, mat_lead, maj_lead, _snap(rules.board, sai_side, opp_side)])

		var rl: int = rules.board.count_pieces(MangqiPiece.ColorSide.RED)
		var bl: int = rules.board.count_pieces(MangqiPiece.ColorSide.BLACK)
		if rl <= 3 and bl <= 3 and noncap_streak >= 60:
			end_reason = "draw"
			draw_detail = "sim_force_draw streak=%d R=%d B=%d" % [noncap_streak, rl, bl]
			break

	var out_i: int = rules.get_outcome()
	if end_reason == "draw":
		pass
	elif out_i == MangqiWinCondition.Outcome.NONE:
		end_reason = "timeout"
	elif rules.lost_by_chase:
		end_reason = "chase"
	elif out_i == MangqiWinCondition.Outcome.DRAW:
		end_reason = "draw"
		draw_detail = "rules_DRAW"
	else:
		end_reason = "wipe"

	var winner := "timeout"
	if out_i == MangqiWinCondition.Outcome.DRAW or end_reason == "draw":
		winner = "draw"
	elif out_i == MangqiWinCondition.Outcome.RED_WIN:
		winner = red_id
	elif out_i == MangqiWinCondition.Outcome.BLACK_WIN:
		winner = black_id

	var red_left: int = rules.board.count_pieces(MangqiPiece.ColorSide.RED)
	var black_left: int = rules.board.count_pieces(MangqiPiece.ColorSide.BLACK)
	var dark_left: int = MangqiAiEval.count_dark(rules.board)
	var plies: int = rules.plies_played
	var match_ok: bool = (winner == expect_winner and plies == expect_plies \
			and red_left == expect_red_left and black_left == expect_black_left \
			and dark_left == expect_dark)
	snap_end = _snap(rules.board, sai_side, opp_side)

	# Who lost gen first
	var first_gen_loser := "neither_or_both_alive"
	if sai_gen_lost_ply > 0 and (opp_gen_lost_ply < 0 or sai_gen_lost_ply < opp_gen_lost_ply):
		first_gen_loser = "Sai_first"
	elif opp_gen_lost_ply > 0 and (sai_gen_lost_ply < 0 or opp_gen_lost_ply < sai_gen_lost_ply):
		first_gen_loser = "Opp_first"
	elif sai_gen_lost_ply > 0 and sai_gen_lost_ply == opp_gen_lost_ply:
		first_gen_loser = "SAME_PLY_mutual"

	lines.append("==== %s %s ====" % [gid, title])
	lines.append("seed=%d red=%s black=%s plies=%d winner=%s reason=%s MATCH=%s flips=%d caps=%d quiets=%d" % [
		seed_g, red_id, black_id, plies, winner, end_reason, str(match_ok), flips, caps, quiets
	])
	if draw_detail != "":
		lines.append("DRAW_DETAIL " + draw_detail)
	lines.append("OPEN_SNAP " + snap_open)
	lines.append("HANDOFF ply=%d sai_moves=%d snap=%s" % [handoff_ply, sai_moves_at_handoff, snap_handoff])
	lines.append("SAI_GEN_LOST ply=%d note=%s" % [sai_gen_lost_ply, sai_gen_loss_note])
	lines.append("OPP_GEN_LOST ply=%d note=%s" % [opp_gen_lost_ply, opp_gen_loss_note])
	lines.append("FIRST_GEN_LOSER %s" % first_gen_loser)
	lines.append("FIRST_MAT_NEG ply=%d  FIRST_MAJ_NEG ply=%d" % [first_mat_neg_ply, first_major_neg_ply])
	lines.append("SAI_FLIPS open=%d(own=%d opp=%d) caps_open=%d | post=%d(own=%d opp=%d) caps_post=%d | sai_gen_trades=%d" % [
		open_sai_flips, open_sai_own_flips, open_sai_opp_flips, open_sai_caps,
		post_sai_flips, post_sai_own_flips, post_sai_opp_flips, post_sai_caps, sai_gen_trades_by_sai
	])
	lines.append("END_SNAP " + snap_end)
	lines.append("END_INV Sai=%s Opp(%s)=%s" % [
		str(_inventory(rules.board, sai_side)["by_type"]),
		_label(opp_id),
		str(_inventory(rules.board, opp_side)["by_type"])
	])
	lines.append("EVENTS:")
	for e in events:
		lines.append("  " + str(e))
	lines.append("")

func _snap(board: MangqiBoard, sai: MangqiPiece.ColorSide, opp: MangqiPiece.ColorSide) -> String:
	return "mat S%d/O%d maj=%d Sgen=%s Ogen=%s Smaj_rev=%d Omaj_rev=%d dark=%d" % [
		_mat(board, sai), _mat(board, opp),
		MangqiScaledAi.major_lead(board, sai),
		str(_has_gen(board, sai)), str(_has_gen(board, opp)),
		_maj_count(board, sai), _maj_count(board, opp),
		MangqiAiEval.count_dark(board)
	]

func _mat(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	return board.count_pieces(side)

func _has_gen(board: MangqiBoard, side: MangqiPiece.ColorSide) -> bool:
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and p.is_on_board and p.color == side and p.type == MangqiPiece.Type.GENERAL:
				return true
	return false

func _maj_count(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var n := 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or p.color != side:
				continue
			if p.type == MangqiPiece.Type.GENERAL or p.type == MangqiPiece.Type.CHARIOT:
				n += 1
	return n

func _tn(t: int) -> String:
	return str(MangqiPiece.TYPE_NAMES.get(t, "?"))

func _face(p: MangqiPiece) -> String:
	return "" if p.is_revealed else "暗"

func _side_ch(c: MangqiPiece.ColorSide) -> String:
	return "紅" if c == MangqiPiece.ColorSide.RED else "黑"

func _label(id: String) -> String:
	match id:
		"easy":
			return "GPT"
		"mid":
			return "Grok"
		"sai":
			return "Sai"
		"diff1":
			return "難1"
		_:
			return id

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

func _needs_chase(tier_id: String) -> bool:
	return tier_id in ["sai", "doubao", "gemini"]

func _choose(ai, tier_id: String, board: MangqiBoard, side: MangqiPiece.ColorSide, chase: MangqiChaseDelay) -> MangqiMove:
	if _needs_chase(tier_id):
		return ai.choose_move(board, side, chase)
	return ai.choose_move(board, side)

func _move_in(legal: Array, move: MangqiMove) -> bool:
	for m in legal:
		if m.from_x == move.from_x and m.from_y == move.from_y \
				and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
			return true
	return false

func _inventory(board: MangqiBoard, side: MangqiPiece.ColorSide) -> Dictionary:
	var names := {
		MangqiPiece.Type.GENERAL: "將",
		MangqiPiece.Type.CHARIOT: "車",
		MangqiPiece.Type.HORSE: "馬",
		MangqiPiece.Type.CANNON: "炮",
		MangqiPiece.Type.ADVISOR: "士",
		MangqiPiece.Type.ELEPHANT: "象",
		MangqiPiece.Type.SOLDIER: "卒",
	}
	var by_type := {}
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or p.color != side:
				continue
			var nm: String = names.get(p.type, "?")
			var key: String = nm if p.is_revealed else (nm + "暗")
			by_type[key] = int(by_type.get(key, 0)) + 1
	return {"by_type": by_type}
