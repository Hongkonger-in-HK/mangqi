## Headless: 四人阿隆哥回棋 — 只動本半；對方未回只撤自己；對方已回撤一組；翻棋不可回。
extends SceneTree

func _fail(msg: String) -> void:
	push_error("SMOKE_FOUR_UNDO_FAIL: " + msg)
	print("SMOKE_FOUR_UNDO_FAIL")
	quit(1)

func _init() -> void:
	var ok := true
	ok = _test_undo_own_only_when_last() and ok
	ok = _test_undo_pair_when_first() and ok
	ok = _test_refuse_flip() and ok
	ok = _test_other_half_untouched() and ok
	if ok:
		print("SMOKE_FOUR_UNDO_OK")
		quit(0)
	else:
		quit(1)

func _make_sess_longge_left() -> MangqiFourMatchSession:
	var sess := MangqiFourMatchSession.new()
	sess.set_four_cast([
		MangqiCornerCast.Id.LONGGE,
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.LETIAN,
	])
	sess.start_match(MangqiFourMatchSession.AiLevel.EASY, MangqiFourMatchSession.Mode.PVP)
	return sess

func _clear_set_colors(sess: MangqiFourMatchSession) -> MangqiBoard:
	var board: MangqiBoard = sess.rules.board
	board.clear()
	sess.rules.colors_assigned = true
	sess.rules.player_color = MangqiPiece.ColorSide.RED
	sess.rules.opponent_color = MangqiPiece.ColorSide.BLACK
	return board

func _at(board: MangqiBoard, x: int, y: int) -> String:
	var p: MangqiPiece = board.get_piece(x, y)
	if p == null:
		return "."
	return "%s%s%s" % [
		"R" if p.color == MangqiPiece.ColorSide.RED else "B",
		p.display_name(),
		"" if p.is_revealed else "?"
	]

## 對方尚未在本半回應：只回自己那一步（後一步）。
func _test_undo_own_only_when_last() -> bool:
	var sess := _make_sess_longge_left()
	var board := _clear_set_colors(sess)
	board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	# Cycle: 玩家左 first.
	sess.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	sess.rules.plies_played = 2
	if not sess.try_player_move(MangqiMove.new(1, 1, 1, 2, false, false)):
		_fail("player move")
		return false
	# Now opp-left to move; last left ply is player's → own-only.
	var rt: MangqiCornerCastRuntime = sess._rt_player_left
	var avail: MangqiCornerCastRuntime = sess.undo_runtime_available()
	if avail != rt:
		_fail("undo not available after own move avail=%s" % str(avail))
		return false
	var uses: int = rt.undo_uses_left
	var result: Dictionary = rt.try_undo_one_ply(sess)
	if not result.get("ok", false) or int(result.get("plies", 0)) != 1:
		_fail("own-only undo: %s" % str(result))
		return false
	if rt.undo_uses_left != uses - 1:
		_fail("uses not consumed")
		return false
	board = sess.rules.board
	if _at(board, 1, 1).find("車") < 0 or board.get_piece(1, 2) != null:
		_fail("own not restored %s/%s" % [_at(board, 1, 1), _at(board, 1, 2)])
		return false
	if _at(board, 2, 1).find("卒") < 0:
		_fail("opp should be untouched %s" % _at(board, 2, 1))
		return false
	if _at(board, 5, 0).find("馬") < 0:
		_fail("right half touched")
		return false
	print("FOUR_UNDO_OWN_ONLY_OK")
	return true

## 自己先走、對方已在本半回應：連同對方那一步一併回。
func _test_undo_pair_when_first() -> bool:
	var sess := _make_sess_longge_left()
	var board := _clear_set_colors(sess)
	board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	sess.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	sess.rules.plies_played = 2
	if not sess.try_player_move(MangqiMove.new(1, 1, 1, 2, false, false)):
		_fail("player first move")
		return false
	# Opp left replies.
	if sess.rules.phase != MangqiFourMatchRules.Phase.OPP_LEFT:
		# May have passed to elsewhere if left opp has no move — force.
		sess.rules.phase = MangqiFourMatchRules.Phase.OPP_LEFT
	if not sess.try_player_move(MangqiMove.new(2, 1, 2, 2, false, false)):
		_fail("opp reply phase=%d" % sess.rules.phase)
		return false
	var rt: MangqiCornerCastRuntime = sess._rt_player_left
	var result: Dictionary = rt.try_undo_one_ply(sess)
	if not result.get("ok", false) or int(result.get("plies", 0)) != 2:
		_fail("pair undo: %s" % str(result))
		return false
	board = sess.rules.board
	if _at(board, 1, 1).find("車") < 0 or board.get_piece(1, 2) != null:
		_fail("player not restored %s/%s" % [_at(board, 1, 1), _at(board, 1, 2)])
		return false
	if _at(board, 2, 1).find("卒") < 0 or board.get_piece(2, 2) != null:
		_fail("opp not restored %s/%s" % [_at(board, 2, 1), _at(board, 2, 2)])
		return false
	if _at(board, 5, 1).find("象") < 0:
		_fail("right half touched on pair")
		return false
	print("FOUR_UNDO_PAIR_OK")
	return true

func _test_refuse_flip() -> bool:
	var sess := _make_sess_longge_left()
	var board := _clear_set_colors(sess)
	board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(2, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false))
	sess.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	sess.rules.plies_played = 2
	if not sess.try_player_move(MangqiMove.new(1, 1, 1, 2, false, false)):
		_fail("pre-flip move")
		return false
	sess.rules.phase = MangqiFourMatchRules.Phase.OPP_LEFT
	if not sess.try_player_move(MangqiMove.new(2, 2, 2, 2, true, false)):
		_fail("opp flip")
		return false
	var rt: MangqiCornerCastRuntime = sess._rt_player_left
	var uses: int = rt.undo_uses_left
	var result: Dictionary = rt.try_undo_one_ply(sess)
	if result.get("ok", false) or rt.undo_uses_left != uses:
		_fail("should refuse flip undo %s" % str(result))
		return false
	print("FOUR_UNDO_REFUSE_FLIP_OK")
	return true

func _test_other_half_untouched() -> bool:
	var sess := MangqiFourMatchSession.new()
	sess.set_four_cast([
		MangqiCornerCast.Id.LONGGE,
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.LETIAN,
	])
	sess.start_match(MangqiFourMatchSession.AiLevel.EASY, MangqiFourMatchSession.Mode.PVP)
	var board := _clear_set_colors(sess)
	board.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	board.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, true))
	# Right half player move first (record right ply).
	sess.rules.phase = MangqiFourMatchRules.Phase.PLAYER_RIGHT
	sess.rules.plies_played = 4
	if not sess.try_player_move(MangqiMove.new(5, 0, 5, 1, false, false)):
		_fail("right move")
		return false
	# Left half player LONGGE move.
	sess.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	if not sess.try_player_move(MangqiMove.new(1, 0, 1, 1, false, false)):
		_fail("left move")
		return false
	var rt: MangqiCornerCastRuntime = sess._rt_player_left
	var result: Dictionary = rt.try_undo_one_ply(sess)
	if not result.get("ok", false):
		_fail("left undo failed %s" % str(result))
		return false
	board = sess.rules.board
	if _at(board, 1, 0).find("車") < 0:
		_fail("left not restored %s" % _at(board, 1, 0))
		return false
	if _at(board, 5, 1).find("馬") < 0:
		_fail("right half was undone %s" % _at(board, 5, 1))
		return false
	print("FOUR_UNDO_HALF_ISOLATION_OK")
	return true
