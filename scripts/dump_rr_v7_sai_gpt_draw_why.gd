## Replay Sai-GPT draw; once black_left==1, log Sai legal captures of 將 and chosen moves.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var seed_g: int = 37297
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_g
	var rules := MangqiMatchRules.new()
	rules.start_new_match(rng)
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = seed_g + 11
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = seed_g + 22
	var red_ai: MangqiSaiAi = MangqiSaiAi.new(rng_b)
	var black_ai: MangqiEasyAi = MangqiEasyAi.new(rng_a)

	var last_move: MangqiMove = null
	var guard := 0
	var open_legal: Array = rules.get_legal_moves()
	var open: MangqiMove = open_legal[rng.randi_range(0, open_legal.size() - 1)]
	rules.try_play_move(open)
	last_move = MangqiMove.new(open.from_x, open.from_y, open.to_x, open.to_y, open.is_flip, open.is_capture)
	guard = 1
	if open.is_flip:
		var revealed: MangqiPiece = rules.board.get_piece(open.from_x, open.from_y)
		if revealed != null and int(revealed.color) == int(MangqiPiece.ColorSide.RED):
			red_ai.moves_made = 1

	var lone_from: int = -1
	var sample: Array = []
	while rules.get_outcome() == MangqiWinCondition.Outcome.NONE and guard < 400:
		var side: MangqiPiece.ColorSide = rules.side_to_move
		var legal: Array = rules.get_legal_moves()
		if legal.is_empty():
			break
		var is_red: bool = (side == MangqiPiece.ColorSide.RED)
		var bl: int = rules.board.count_pieces(MangqiPiece.ColorSide.BLACK)
		var move: MangqiMove = null
		if is_red:
			red_ai.last_opp_move = last_move
			if bl <= 1:
				if lone_from < 0:
					lone_from = guard
					print("LONE_GEN_START ply=", guard)
					_pos(rules.board)
				var caps_gen: Array = []
				var adj: Array = []
				var gx := -1
				var gy := -1
				for x in MangqiBoard.WIDTH:
					for y in MangqiBoard.HEIGHT:
						var p: MangqiPiece = rules.board.get_piece(x, y)
						if p != null and p.is_on_board and p.color == MangqiPiece.ColorSide.BLACK:
							gx = x
							gy = y
				for m in legal:
					if m.is_capture and m.to_x == gx and m.to_y == gy:
						var atk: MangqiPiece = rules.board.get_piece(m.from_x, m.from_y)
						caps_gen.append("%s %d,%d->%d,%d" % [_nm(atk.type if atk else -1), m.from_x, m.from_y, m.to_x, m.to_y])
					elif not m.is_flip and abs(m.to_x - gx) + abs(m.to_y - gy) == 1:
						var atk2: MangqiPiece = rules.board.get_piece(m.from_x, m.from_y)
						adj.append("%s %d,%d->%d,%d" % [_nm(atk2.type if atk2 else -1), m.from_x, m.from_y, m.to_x, m.to_y])
				move = red_ai.choose_move(rules.board, side, rules.chase_delay)
				var desc := "?"
				if move != null:
					var mp: MangqiPiece = rules.board.get_piece(move.from_x, move.from_y)
					desc = "%s %d,%d->%d,%d flip=%s cap=%s handoff=%s" % [
						_nm(mp.type if mp and not move.is_flip else -1),
						move.from_x, move.from_y, move.to_x, move.to_y,
						move.is_flip, move.is_capture, red_ai.last_handoff_diff5
					]
				if sample.size() < 25 or caps_gen.size() > 0 or guard % 20 == 0:
					print("ply=", guard, " dist=", _min_dist(rules.board, gx, gy), " can_eat=", caps_gen, " step_adj=", adj.size(), " choose=", desc)
					sample.append(guard)
			else:
				move = red_ai.choose_move(rules.board, side, rules.chase_delay)
		else:
			move = black_ai.choose_move(rules.board, side)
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
		guard += 1

	print("END ply=", guard, " outcome=", rules.get_outcome(), " lone_from=", lone_from)
	_pos(rules.board)
	quit()

func _nm(t) -> String:
	if typeof(t) != TYPE_INT and typeof(t) != TYPE_FLOAT:
		return "?"
	var ti: int = int(t)
	match ti:
		0: return "將"
		1: return "車"
		2: return "馬"
		3: return "炮"
		4: return "士"
		5: return "象"
		6: return "卒"
		_: return "?"

func _min_dist(board: MangqiBoard, gx: int, gy: int) -> int:
	var best: int = 999
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or p.color != MangqiPiece.ColorSide.RED or not p.is_revealed:
				continue
			var d: int = abs(x - gx) + abs(y - gy)
			if d < best:
				best = d
	return best

func _pos(board: MangqiBoard) -> void:
	for side in [MangqiPiece.ColorSide.RED, MangqiPiece.ColorSide.BLACK]:
		var lab := "紅Sai" if side == MangqiPiece.ColorSide.RED else "黑GPT"
		var parts: Array = []
		for x in MangqiBoard.WIDTH:
			for y in MangqiBoard.HEIGHT:
				var p: MangqiPiece = board.get_piece(x, y)
				if p != null and p.is_on_board and p.color == side:
					parts.append("%s@%d,%d" % [_nm(p.type), x, y])
		print(lab, " ", parts)

func _in(legal: Array, move: MangqiMove) -> bool:
	for m in legal:
		if m.from_x == move.from_x and m.from_y == move.from_y and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
			return true
	return false
