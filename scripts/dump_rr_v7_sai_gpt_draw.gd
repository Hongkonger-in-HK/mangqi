## One-off: replay RR V7 GPT vs Sai game2 (draw) and dump remaining pieces.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	# pair_idx easy-sai = 1; g=1; seed=37000+200+97=37297; a_is_red=false → red=sai black=easy
	var seed_g: int = 37297
	var a_is_red: bool = false
	var sim = load("res://scripts/sim_classic_ai_roundrobin_v7.gd")
	# inline replay copying _play_one end inventory
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_g
	var rules := MangqiMatchRules.new()
	rules.start_new_match(rng)
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = seed_g + 11
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = seed_g + 22
	var red_ai = MangqiSaiAi.new(rng_b)  # sai is b
	var black_ai = MangqiEasyAi.new(rng_a)  # easy is a
	# Wait: a=easy, b=sai, a_is_red=false → red=sai uses ai_b=rng_b, black=easy uses ai_a=rng_a
	red_ai = MangqiSaiAi.new(rng_b)
	black_ai = MangqiEasyAi.new(rng_a)

	var flips := 0
	var caps := 0
	var quiets := 0
	var guard := 0
	var last_move: MangqiMove = null
	var open_legal: Array = rules.get_legal_moves()
	var open: MangqiMove = open_legal[rng.randi_range(0, open_legal.size() - 1)]
	rules.try_play_move(open)
	last_move = MangqiMove.new(open.from_x, open.from_y, open.to_x, open.to_y, open.is_flip, open.is_capture)
	flips += 1
	guard = 1
	if open.is_flip:
		var revealed: MangqiPiece = rules.board.get_piece(open.from_x, open.from_y)
		if revealed != null and int(revealed.color) == int(MangqiPiece.ColorSide.RED):
			red_ai.moves_made = 1

	while rules.get_outcome() == MangqiWinCondition.Outcome.NONE and guard < 400:
		var side: MangqiPiece.ColorSide = rules.side_to_move
		var legal: Array = rules.get_legal_moves()
		if legal.is_empty():
			break
		var is_red: bool = (side == MangqiPiece.ColorSide.RED)
		var cur = red_ai if is_red else black_ai
		var move: MangqiMove = null
		if is_red:
			(red_ai as MangqiSaiAi).last_opp_move = last_move
			move = (red_ai as MangqiSaiAi).choose_move(rules.board, side, rules.chase_delay)
		else:
			move = (black_ai as MangqiEasyAi).choose_move(rules.board, side)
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
			flips += 1
		elif move.is_capture:
			caps += 1
		else:
			quiets += 1
		guard += 1

	print("END plies=", guard, " outcome=", rules.get_outcome(), " flips=", flips, " caps=", caps, " quiets=", quiets)
	_dump(rules.board, MangqiPiece.ColorSide.RED, "Sai(紅)")
	_dump(rules.board, MangqiPiece.ColorSide.BLACK, "GPT(黑)")
	quit()

func _in(legal: Array, move: MangqiMove) -> bool:
	for m in legal:
		if m.from_x == move.from_x and m.from_y == move.from_y and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
			return true
	return false

func _dump(board: MangqiBoard, side: MangqiPiece.ColorSide, label: String) -> void:
	var names := {
		MangqiPiece.Type.GENERAL: "將",
		MangqiPiece.Type.CHARIOT: "車",
		MangqiPiece.Type.HORSE: "馬",
		MangqiPiece.Type.CANNON: "炮",
		MangqiPiece.Type.ADVISOR: "士",
		MangqiPiece.Type.ELEPHANT: "象",
		MangqiPiece.Type.SOLDIER: "卒",
	}
	var counts := {}
	var dark := 0
	var total := 0
	var cells: Array = []
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or p.color != side:
				continue
			total += 1
			var nm: String = names.get(p.type, "?")
			if not p.is_revealed:
				dark += 1
				cells.append("%s暗@%d,%d" % [nm, x, y])
			else:
				counts[nm] = int(counts.get(nm, 0)) + 1
				cells.append("%s@%d,%d" % [nm, x, y])
	print(label, " total=", total, " dark=", dark, " revealed=", counts, " cells=", cells)
