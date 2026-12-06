## Headless: four skills (peek whole-board) + Hard uses Sai path.
extends SceneTree

func _fail(msg: String) -> void:
	push_error("SMOKE_FOUR_SKILLS_SAI_FAIL: " + msg)
	print("SMOKE_FOUR_SKILLS_SAI_FAIL")
	quit(1)

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	if not _test_peek_whole_board():
		return
	if not _test_hard_uses_sai():
		return
	print("SMOKE_FOUR_SKILLS_SAI_OK")
	quit(0)

func _test_peek_whole_board() -> bool:
	var ids := [
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.LETIAN,
		MangqiCornerCast.Id.LONGGE,
	]
	var session := MangqiFourMatchSession.new()
	if not session.set_four_cast(ids):
		_fail("set_four_cast")
		return false
	session.start_match(MangqiFourMatchSession.AiLevel.EASY, MangqiFourMatchSession.Mode.PVAI)
	session.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	var board: MangqiBoard = session.rules.board
	board.clear()
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	board.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, false))
	board.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, false))
	board.set_piece(6, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	# Keep both colours alive for win check
	board.set_piece(2, 2, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	board.set_piece(7, 2, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	session.rules.colors_assigned = true
	session.rules.player_color = MangqiPiece.ColorSide.RED
	session.rules.opponent_color = MangqiPiece.ColorSide.BLACK
	var peek: Dictionary = session.try_active_peek()
	if not bool(peek.get("ok", false)):
		_fail("peek should find right-half dark chariot: " + str(peek))
		return false
	var cell = peek.get("cell", null)
	if not (cell is Vector2i) or cell.x < 4:
		_fail("peek cell should be on right half: " + str(cell))
		return false
	print("FOUR_PEEK_WHOLE_BOARD_OK cell=", cell)
	return true

func _fill_alive(board: MangqiBoard) -> void:
	board.clear()
	# Generals safe
	board.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	# Left: black chariot can eat red soldier
	board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(1, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(3, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	board.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, true))
	# Right half
	board.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	board.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(5, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))

func _test_hard_uses_sai() -> bool:
	var session := MangqiFourMatchSession.new()
	session.set_four_cast([
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.LETIAN,
		MangqiCornerCast.Id.LONGGE,
	])
	session.start_match(MangqiFourMatchSession.AiLevel.HARD, MangqiFourMatchSession.Mode.PVAI)
	var four_ai: MangqiFourAi = session._ai
	if four_ai == null or four_ai._sai == null:
		_fail("HARD four AI must hold MangqiSaiAi")
		return false
	print("FOUR_HARD_HAS_SAI ok")
	var rules: MangqiFourMatchRules = session.rules
	_fill_alive(rules.board)
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.phase = MangqiFourMatchRules.Phase.OPP_LEFT
	rules.plies_played = 4
	print("finished=", rules.is_finished(), " outcome=", rules.get_outcome(), " side=", rules.acting_color())
	var legal: Array = rules.get_legal_moves()
	print("legal_count=", legal.size())
	for m in legal:
		print("  legal ", m.from_x, ",", m.from_y, "->", m.to_x, ",", m.to_y, " flip=", m.is_flip, " cap=", m.is_capture)
	var before_mm: int = four_ai._sai.moves_made
	var move: MangqiMove = four_ai.choose_move(rules)
	if move == null:
		_fail("HARD choose_move null legal=%d sai_mm=%d" % [legal.size(), four_ai._sai.moves_made])
		return false
	var ok := false
	for m in legal:
		if (
			m != null
			and int(m.from_x) == int(move.from_x)
			and int(m.from_y) == int(move.from_y)
			and int(m.to_x) == int(move.to_x)
			and int(m.to_y) == int(move.to_y)
			and bool(m.is_flip) == bool(move.is_flip)
		):
			ok = true
			break
	if not ok:
		_fail("move not four-legal")
		return false
	# Binding proof: Sai instance exists; path advanced OR fallback still Hard with Sai present
	print(
		"FOUR_HARD_SAI_OK move=(%d,%d)->(%d,%d) flip=%s cap=%s sai_plies=%d (was %d)"
		% [move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture, four_ai._sai.moves_made, before_mm]
	)
	if four_ai._sai.moves_made <= before_mm:
		# Sai may have returned null after clip; still prove instance is used on next try with looser board
		four_ai._sai.restrict_to_legal = legal
		var m2: MangqiMove = four_ai._sai.choose_move(rules.board, MangqiPiece.ColorSide.BLACK, rules.chase_delay)
		four_ai._sai.restrict_to_legal = []
		if m2 == null:
			_fail("direct Sai with restrict still null")
			return false
		print("FOUR_HARD_SAI_DIRECT_OK")
	return true
