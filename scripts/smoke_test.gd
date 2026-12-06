extends SceneTree

func _init() -> void:
	var ok := true
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var rules := MangqiMatchRules.new()
	rules.start_new_match(rng)
	if rules.colors_assigned or rules.first_mover_color >= 0:
		push_error("FAIL: colors should be unassigned at start")
		ok = false
	if rules.side_to_move != MangqiPiece.ColorSide.RED:
		# Internal placeholder only; first flip assigns real seats.
		push_error("FAIL: placeholder side should start RED")
		ok = false
	var legal: Array = rules.get_legal_moves()
	if legal.is_empty() or not legal[0].is_flip:
		push_error("FAIL: first moves must be flips")
		ok = false
	# Non-flip first move must fail
	var bad := MangqiMove.new(0, 0, 1, 0)
	if rules.try_play_move(bad):
		push_error("FAIL: non-flip first move accepted")
		ok = false
	var flip: MangqiMove = legal[0]
	var before: MangqiPiece = rules.board.get_piece(flip.from_x, flip.from_y)
	var revealed_color: int = before.color
	if not rules.try_play_move(flip):
		push_error("FAIL: flip rejected")
		ok = false
	if not rules.colors_assigned or rules.first_mover_color != revealed_color:
		push_error("FAIL: first flip should assign first_mover_color to revealed")
		ok = false
	var opp: int = (
		MangqiPiece.ColorSide.BLACK
		if revealed_color == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)
	if rules.side_to_move != opp:
		push_error("FAIL: after first flip, side_to_move should be opponent color")
		ok = false
	# Display-only convention: red General is 帥; black General remains 將.
	var red_general := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true)
	var black_general := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true)
	if red_general.display_name() != "帥" or black_general.display_name() != "將":
		push_error("FAIL: general display should be red 帥 / black 將")
		ok = false
	# Display-only: red SOLDIER is 兵; black remains 卒.
	var red_soldier := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)
	var black_soldier := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true)
	if red_soldier.display_name() != "兵" or black_soldier.display_name() != "卒":
		push_error("FAIL: soldier display should be red 兵 / black 卒")
		ok = false
	# Capture: soldier eats general (material only); general cannot eat soldier
	var a := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)
	var g := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true)
	if not MangqiCaptureRules.can_capture(a, g):
		push_error("FAIL: soldier should eat general")
		ok = false
	if MangqiCaptureRules.can_capture(g, a):
		push_error("FAIL: general must not eat soldier")
		ok = false
	# Capturing general does NOT end the game if opponent still has pieces
	var board := MangqiBoard.new()
	board.clear()
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	board.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	if MangqiWinCondition.evaluate(board) != MangqiWinCondition.Outcome.NONE:
		push_error("FAIL: capturing general alone should not end game")
		ok = false
	# Wipe all opponent pieces wins
	board.clear()
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	if MangqiWinCondition.evaluate(board) != MangqiWinCondition.Outcome.RED_WIN:
		push_error("FAIL: wipe all should be red win")
		ok = false
	# Resign
	if MangqiWinCondition.on_resign(MangqiPiece.ColorSide.RED) != MangqiWinCondition.Outcome.BLACK_WIN:
		push_error("FAIL: resign should give opponent win")
		ok = false
	# Session: human gets revealed color; no forced human=Red
	for level in [MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.AiLevel.MID, MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.AiLevel.HIDDEN]:
		var session := MangqiMatchSession.new()
		session.start_match(level)
		if session.human_color >= 0 or session.colors_assigned():
			push_error("FAIL: seat colors must be unset before first flip level %s" % level)
			ok = false
			continue
		if not session.is_human_to_move() or session.needs_ai_move():
			push_error("FAIL: human should open first flip level %s" % level)
			ok = false
			continue
		var flips: Array = session.rules.get_legal_moves()
		if flips.is_empty():
			push_error("FAIL: no flips level %s" % level)
			ok = false
			continue
		var f: MangqiMove = flips[0]
		var dark: MangqiPiece = session.rules.board.get_piece(f.from_x, f.from_y)
		var expect_human: int = dark.color
		if not session.try_player_move(f):
			push_error("FAIL: player flip failed for level %s" % level)
			ok = false
			continue
		if session.human_color != expect_human:
			push_error("FAIL: human should get revealed color level %s" % level)
			ok = false
			continue
		var expect_ai: int = (
			MangqiPiece.ColorSide.BLACK
			if expect_human == MangqiPiece.ColorSide.RED
			else MangqiPiece.ColorSide.RED
		)
		if session.ai_color != expect_ai:
			push_error("FAIL: AI should get opposite color level %s" % level)
			ok = false
			continue
		if not session.needs_ai_move():
			push_error("FAIL: AI should move after first flip level %s" % level)
			ok = false
			continue
		if not session.request_ai_move():
			push_error("FAIL: AI move failed for level %s" % level)
			ok = false
	# Easy miss rate constant sanity
	if MangqiEasyAi.MISS_RISKY_CAPTURE_RATE < 0.30:
		push_error("FAIL: Easy miss rate should be ~10%%")
		ok = false
	# Hard values wipe-all strongly
	if MangqiAiEval.evaluate(board, MangqiPiece.ColorSide.RED) < 50000:
		push_error("FAIL: wipe-all eval should be strongly positive")
		ok = false
	if ok:
		print("SMOKE_OK")
	else:
		print("SMOKE_FAIL")
	quit(0 if ok else 1)
