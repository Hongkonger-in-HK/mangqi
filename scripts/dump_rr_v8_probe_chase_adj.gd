extends SceneTree
func _init() -> void:
	call_deferred("_r")
func _r() -> void:
	var seed_g := 38297
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_g
	var rules := MangqiMatchRules.new()
	rules.start_new_match(rng)
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = seed_g + 11
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = seed_g + 22
	var gpt = MangqiEasyAi.new(rng_a)
	var sai := MangqiSaiAi.new(rng_b)
	sai.reset_script()
	var last_move: MangqiMove = null
	var guard := 0
	var open_legal: Array = rules.get_legal_moves()
	var open: MangqiMove = open_legal[rng.randi_range(0, open_legal.size() - 1)]
	rules.try_play_move(open)
	last_move = MangqiMove.new(open.from_x, open.from_y, open.to_x, open.to_y, open.is_flip, open.is_capture)
	guard = 1
	if open.is_flip:
		var rev: MangqiPiece = rules.board.get_piece(open.from_x, open.from_y)
		if rev != null and int(rev.color) == int(MangqiPiece.ColorSide.RED):
			sai.moves_made = 1
	var did := false
	while rules.get_outcome() == MangqiWinCondition.Outcome.NONE and guard < 400:
		var side: MangqiPiece.ColorSide = rules.side_to_move
		var legal: Array = rules.get_legal_moves()
		var is_red: bool = side == MangqiPiece.ColorSide.RED
		var move: MangqiMove = null
		if is_red:
			sai.last_opp_move = last_move
			var streak: int = 0
			if rules.chase_delay.current_pursuit_side == int(side):
				streak = rules.chase_delay.pursuit_streak
			if streak >= 14 and not did:
				did = true
				var lead: int = MangqiScaledAi.major_lead(rules.board, side)
				var n_cap := 0
				var adj_can := 0
				var adj_cannot := 0
				for m in legal:
					if m.is_flip:
						continue
					var t: MangqiPiece = rules.board.get_piece(m.to_x, m.to_y)
					if t != null and t.is_revealed and int(t.color) != int(side):
						n_cap += 1
						print("CAP from=", m.from_x, ",", m.from_y, " to=", m.to_x, ",", m.to_y, " tgt_type=", int(t.type))
				for x in range(MangqiBoard.WIDTH):
					for y in range(MangqiBoard.HEIGHT):
						var p: MangqiPiece = rules.board.get_piece(x, y)
						if p == null or not p.is_on_board or int(p.color) != int(side) or not p.is_revealed:
							continue
						for d_i in range(4):
							var dx: int = [1, -1, 0, 0][d_i]
							var dy: int = [0, 0, 1, -1][d_i]
							var nx: int = x + dx
							var ny: int = y + dy
							if not rules.board.is_in_bounds(nx, ny):
								continue
							var e: MangqiPiece = rules.board.get_piece(nx, ny)
							if e == null or not e.is_revealed or int(e.color) == int(side):
								continue
							var can: bool = MangqiCaptureRules.can_capture(p, e)
							print("ADJ own_type=", int(p.type), " @", x, ",", y, " enemy_type=", int(e.type), " @", nx, ",", ny, " can=", can)
							if can:
								adj_can += 1
							else:
								adj_cannot += 1
				print("SUMMARY ply=", rules.plies_played + 1, " streak=", streak, " warn=", rules.chase_delay.warning_count, " lead=", lead, " n_cap=", n_cap, " adj_can=", adj_can, " adj_cannot=", adj_cannot)
			move = sai.choose_move(rules.board, side, rules.chase_delay)
		else:
			move = gpt.choose_move(rules.board, side)
		if move == null:
			break
		var matched: MangqiMove = null
		for m2 in legal:
			if m2.from_x == move.from_x and m2.from_y == move.from_y and m2.to_x == move.to_x and m2.to_y == move.to_y and m2.is_flip == move.is_flip:
				matched = m2
				break
		move = matched if matched != null else (legal[0] if legal.size() > 0 else null)
		if move == null or not rules.try_play_move(move):
			break
		last_move = MangqiMove.new(move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture)
		guard += 1
	print("DONE plies=", rules.plies_played, " chase=", rules.lost_by_chase)
	quit()
