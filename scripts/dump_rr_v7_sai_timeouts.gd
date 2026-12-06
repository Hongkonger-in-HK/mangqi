## Replay Sai's 3 timeout games: flip counts, dark left, who flipped.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_one("Grok紅 vs Sai黑", 38000, "mid", "sai")
	_one("Sai紅 vs Grok黑", 38097, "sai", "mid")
	_one("Sai紅 vs 難5黑", 39200, "sai", "diff5")
	quit()

func _make(id: String, rng: RandomNumberGenerator):
	match id:
		"mid":
			return MangqiMidAi.new(rng)
		"sai":
			return MangqiSaiAi.new(rng)
		"diff5":
			return MangqiScaledAi.new(rng, 5)
		_:
			return MangqiEasyAi.new(rng)

func _one(title: String, seed_g: int, red_id: String, black_id: String) -> void:
	print("==== ", title, " seed=", seed_g)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_g
	var rules := MangqiMatchRules.new()
	rules.start_new_match(rng)
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = seed_g + 11
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = seed_g + 22
	# In RR, ai_a gets +11 for a_id, ai_b +22 for b_id; red/black mapped by color.
	# Here we pass final red/black ids directly with rng_a for red, rng_b for black — WRONG vs RR.
	# Reconstruct: for mid vs sai g0: a=mid b=sai a_is_red → red=mid rng_a(+11), black=sai rng_b(+22)
	# for sai vs mid g1: a=mid b=sai !a_is_red → red=sai rng_b(+22), black=mid rng_a(+11)
	# for sai vs diff5 g0: a=sai b=diff5 a_is_red → red=sai rng_a, black=diff5 rng_b
	var red_ai
	var black_ai
	if title.begins_with("Grok紅"):
		red_ai = _make("mid", rng_a)
		black_ai = _make("sai", rng_b)
	elif title.begins_with("Sai紅 vs Grok"):
		red_ai = _make("sai", rng_b)
		black_ai = _make("mid", rng_a)
	else:
		red_ai = _make("sai", rng_a)
		black_ai = _make("diff5", rng_b)

	var last_move: MangqiMove = null
	var guard := 0
	var flips_r := 0
	var flips_b := 0
	var caps := 0
	var quiets := 0
	var open_legal: Array = rules.get_legal_moves()
	var open: MangqiMove = open_legal[rng.randi_range(0, open_legal.size() - 1)]
	var open_side_before = rules.side_to_move
	rules.try_play_move(open)
	last_move = MangqiMove.new(open.from_x, open.from_y, open.to_x, open.to_y, open.is_flip, open.is_capture)
	guard = 1
	if open.is_flip:
		var rev: MangqiPiece = rules.board.get_piece(open.from_x, open.from_y)
		if rev != null:
			if rev.color == MangqiPiece.ColorSide.RED:
				flips_r += 1
				if red_ai is MangqiSaiAi:
					red_ai.moves_made = 1
				elif red_ai is MangqiMidAi:
					red_ai.moves_made = 1
				elif red_ai is MangqiScaledAi:
					red_ai.moves_made = 1
			else:
				flips_b += 1
				if black_ai is MangqiSaiAi:
					black_ai.moves_made = 1
				elif black_ai is MangqiMidAi:
					black_ai.moves_made = 1
				elif black_ai is MangqiScaledAi:
					black_ai.moves_made = 1

	while rules.get_outcome() == MangqiWinCondition.Outcome.NONE and guard < 400:
		var side: MangqiPiece.ColorSide = rules.side_to_move
		var legal: Array = rules.get_legal_moves()
		if legal.is_empty():
			break
		var is_red: bool = side == MangqiPiece.ColorSide.RED
		var cur = red_ai if is_red else black_ai
		var move: MangqiMove = null
		if cur is MangqiSaiAi:
			(cur as MangqiSaiAi).last_opp_move = last_move
			move = (cur as MangqiSaiAi).choose_move(rules.board, side, rules.chase_delay)
		elif cur is MangqiMidAi:
			move = (cur as MangqiMidAi).choose_move(rules.board, side)
		elif cur is MangqiScaledAi:
			move = (cur as MangqiScaledAi).choose_move(rules.board, side)
		if move == null:
			break
		if not _in(legal, move):
			var alt = null
			for m in legal:
				if m.from_x == move.from_x and m.from_y == move.from_y and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
					alt = m
					break
			move = alt if alt != null else legal[rng.randi_range(0, legal.size() - 1)]
		if not rules.try_play_move(move):
			break
		last_move = MangqiMove.new(move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture)
		if move.is_flip:
			var landed: MangqiPiece = rules.board.get_piece(move.from_x, move.from_y)
			if landed != null and landed.color == MangqiPiece.ColorSide.RED:
				flips_r += 1
			elif landed != null:
				flips_b += 1
		elif move.is_capture:
			caps += 1
		else:
			quiets += 1
		guard += 1

	var dark_r := 0
	var dark_b := 0
	var tot_r := 0
	var tot_b := 0
	var dark_cells: Array = []
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = rules.board.get_piece(x, y)
			if p == null or not p.is_on_board:
				continue
			if p.color == MangqiPiece.ColorSide.RED:
				tot_r += 1
				if not p.is_revealed:
					dark_r += 1
					dark_cells.append("R@%d,%d" % [x, y])
			else:
				tot_b += 1
				if not p.is_revealed:
					dark_b += 1
					dark_cells.append("B@%d,%d" % [x, y])
	print("plies=", guard, " flips_R=", flips_r, " flips_B=", flips_b, " flips_tot=", flips_r + flips_b, " caps=", caps, " quiets=", quiets)
	print("left R=", tot_r, "(dark ", dark_r, ") B=", tot_b, "(dark ", dark_b, ") dark_tot=", dark_r + dark_b)
	print("quiet_ratio=", float(quiets) / float(maxi(guard, 1)), " flip_ratio=", float(flips_r + flips_b) / float(maxi(guard, 1)))

func _in(legal: Array, move: MangqiMove) -> bool:
	for m in legal:
		if m.from_x == move.from_x and m.from_y == move.from_y and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
			return true
	return false
