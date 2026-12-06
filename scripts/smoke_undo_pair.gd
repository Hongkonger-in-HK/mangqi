## Headless: 阿隆哥回棋一組（經典）＋印出明確結果。
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_UNDO_PAIR_FAIL " + msg)
	quit(1)

func _run() -> void:
	if not _test_opp_not_moved():
		return
	if not _test_opp_moved_capture():
		return
	if not _test_pvai_opp_capture():
		return
	if not _test_opp_flip():
		return
	if not _test_own_flip_in_pair():
		return
	print("SMOKE_UNDO_PAIR_OK")
	quit(0)

func _pvai() -> MangqiMatchSession:
	var sess := MangqiMatchSession.new()
	sess.set_character(MangqiCornerCast.Id.LONGGE)
	sess.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	sess.rules.board.clear()
	sess.rules.colors_assigned = true
	sess.rules.first_mover_color = MangqiPiece.ColorSide.RED
	sess.rules.side_to_move = MangqiPiece.ColorSide.RED
	sess.rules.plies_played = 4
	sess.human_color = MangqiPiece.ColorSide.RED
	sess.ai_color = MangqiPiece.ColorSide.BLACK
	return sess

func _at(board: MangqiBoard, x: int, y: int) -> String:
	var p: MangqiPiece = board.get_piece(x, y)
	if p == null or not p.is_on_board:
		return "-"
	var face := "明" if p.is_revealed else "暗"
	var side := "紅" if int(p.color) == int(MangqiPiece.ColorSide.RED) else "黑"
	return "%s%s%s" % [side, MangqiPiece.TYPE_NAMES.get(p.type, "?"), face]

func _test_opp_not_moved() -> bool:
	var sess := _pvai()
	var board: MangqiBoard = sess.rules.board
	board.set_piece(0, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(7, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	if not sess.try_player_move(MangqiMove.new(0, 2, 0, 1)):
		_fail("earlier own move")
		return false
	if not sess.request_ai_move():
		_fail("earlier ai move")
		return false
	if sess.rules.board.get_piece(6, 3) == null or sess.rules.board.get_piece(6, 3).type != MangqiPiece.Type.GENERAL:
		_fail("ai general not forced to 6,3 got %s" % _at(sess.rules.board, 6, 3))
		return false
	if not sess.try_player_move(MangqiMove.new(0, 1, 1, 1)):
		_fail("own second move")
		return false
	if not sess.needs_ai_move():
		_fail("ai should be pending before undo")
		return false
	var uses_before: int = sess.skills.undo_uses_left
	var result: Dictionary = sess.skills.try_undo_one_ply(sess)
	if not result.get("ok", false) or int(result.get("plies", 0)) != 1:
		_fail("undo before opponent reply: %s" % str(result))
		return false
	if sess.skills.undo_uses_left != uses_before - 1:
		_fail("uses not consumed")
		return false
	if _at(sess.rules.board, 0, 1) != "紅車明" or _at(sess.rules.board, 1, 1) != "-":
		_fail("did not undo only own last move %s / %s" % [_at(sess.rules.board, 0, 1), _at(sess.rules.board, 1, 1)])
		return false
	if _at(sess.rules.board, 0, 2) != "-":
		_fail("undid earlier own move too")
		return false
	if _at(sess.rules.board, 6, 3) != "黑將明":
		_fail("undid opponent earlier move")
		return false
	if sess.needs_ai_move() or sess.request_ai_move():
		_fail("pending ai still ran")
		return false
	var again: Dictionary = sess.skills.try_undo_one_ply(sess)
	if again.get("ok", false) or _at(sess.rules.board, 0, 1) != "紅車明" or _at(sess.rules.board, 6, 3) != "黑將明":
		_fail("second undo changed earlier plies: %s" % str(again))
		return false
	print("回棋_對方未動_成功 只撤自己上一手(紅車1,1→0,1) 更早的對方將仍在6,3 沒有多撤 次數消耗 待執行AI已停 不能再撤")
	return true

func _pvp() -> MangqiMatchSession:
	var sess := MangqiMatchSession.new()
	sess.set_character(MangqiCornerCast.Id.LONGGE)
	sess.set_character_b(MangqiCornerCast.Id.JINJIN)
	sess.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVP)
	sess.rules.board.clear()
	sess.rules.colors_assigned = true
	sess.rules.first_mover_color = MangqiPiece.ColorSide.RED
	sess.rules.side_to_move = MangqiPiece.ColorSide.RED
	sess.rules.plies_played = 4
	return sess

func _test_opp_moved_capture() -> bool:
	# Classic PvP so both plies are chosen, not rolled by the AI.
	var sess := _pvp()
	var board: MangqiBoard = sess.rules.board
	board.set_piece(0, 2, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	board.set_piece(3, 3, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(4, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	if not sess.try_player_move(MangqiMove.new(0, 2, 0, 1)):
		_fail("earlier own move")
		return false
	if not sess.try_player_move(MangqiMove.new(3, 3, 3, 2)):
		_fail("earlier opp move")
		return false
	if not sess.try_player_move(MangqiMove.new(4, 0, 5, 0, false, true)):
		_fail("own capture")
		return false
	if not sess.try_player_move(MangqiMove.new(5, 1, 5, 0, false, true)):
		_fail("opp capture")
		return false
	if _at(sess.rules.board, 5, 0) != "黑將明":
		_fail("opp capture did not land")
		return false
	var result: Dictionary = sess.skills.try_undo_one_ply(sess)
	if not result.get("ok", false) or int(result.get("plies", 0)) != 2 or sess.skills.undo_uses_left != 0:
		_fail("pair capture undo: %s uses=%d" % [str(result), sess.skills.undo_uses_left])
		return false
	if _at(sess.rules.board, 4, 0) != "紅車明" or _at(sess.rules.board, 5, 0) != "黑卒明" or _at(sess.rules.board, 5, 1) != "黑將明":
		_fail("pair not restored %s %s %s" % [_at(sess.rules.board, 4, 0), _at(sess.rules.board, 5, 0), _at(sess.rules.board, 5, 1)])
		return false
	if _at(sess.rules.board, 0, 1) != "紅馬明" or _at(sess.rules.board, 3, 2) != "黑馬明":
		_fail("earlier group was rewound")
		return false
	var again: Dictionary = sess.skills.try_undo_one_ply(sess)
	if again.get("ok", false) or _at(sess.rules.board, 0, 1) != "紅馬明" or _at(sess.rules.board, 3, 2) != "黑馬明":
		_fail("second undo reached earlier plies: %s" % str(again))
		return false
	print("回棋_對方已走_成功 對方退一步(黑將吃子5,0→5,1，被吃紅車回4,0) 自己退一步(紅車吃子5,0→4,0，被吃黑卒回5,0) 更早紅馬仍在0,1 更早黑馬仍在3,2 次數消耗 不能再撤更早")
	return true

func _test_pvai_opp_capture() -> bool:
	var sess := _pvai()
	var board: MangqiBoard = sess.rules.board
	board.set_piece(4, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	board.set_piece(6, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	if not sess.try_player_move(MangqiMove.new(4, 0, 5, 0, false, true)):
		_fail("pvai own capture")
		return false
	if not sess.request_ai_move():
		_fail("pvai ai capture")
		return false
	if _at(sess.rules.board, 5, 0) != "黑將明":
		_fail("pvai ai did not recapture %s" % _at(sess.rules.board, 5, 0))
		return false
	var result: Dictionary = sess.skills.try_undo_one_ply(sess)
	if not result.get("ok", false) or int(result.get("plies", 0)) != 2 or sess.skills.undo_uses_left != 0:
		_fail("pvai pair undo: %s" % str(result))
		return false
	if _at(sess.rules.board, 4, 0) != "紅車明" or _at(sess.rules.board, 5, 0) != "黑卒明" or _at(sess.rules.board, 6, 0) != "黑將明":
		_fail("pvai restore %s %s %s" % [_at(sess.rules.board, 4, 0), _at(sess.rules.board, 5, 0), _at(sess.rules.board, 6, 0)])
		return false
	print("回棋_PvAI對方吃子_成功 對方退一步 自己退一步 被吃子回原格 次數消耗")
	return true

func _test_opp_flip() -> bool:
	var sess := _pvai()
	var board: MangqiBoard = sess.rules.board
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(4, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false))
	board.set_piece(2, 2, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	if not sess.try_player_move(MangqiMove.new(0, 0, 1, 0)):
		_fail("move before opp flip")
		return false
	if not sess.request_ai_move():
		_fail("ai flip")
		return false
	var flipped: MangqiPiece = sess.rules.board.get_piece(4, 2)
	if flipped == null or not flipped.is_revealed:
		_fail("opponent step was not a flip")
		return false
	var before_chariot := _at(sess.rules.board, 1, 0)
	var before_src := _at(sess.rules.board, 0, 0)
	var result: Dictionary = sess.skills.try_undo_one_ply(sess)
	if result.get("ok", false) or sess.skills.undo_uses_left != 1:
		_fail("opp flip should refuse without consume: %s" % str(result))
		return false
	if "翻" not in str(result.get("reason", "")):
		_fail("opp flip reason %s" % str(result))
		return false
	if _at(sess.rules.board, 1, 0) != before_chariot or _at(sess.rules.board, 0, 0) != before_src:
		_fail("board changed on refused opp flip")
		return false
	if sess.rules.board.get_piece(4, 2) == null or not sess.rules.board.get_piece(4, 2).is_revealed:
		_fail("flip was reverted")
		return false
	print("回棋_對方翻棋_拒絕 次數未消耗=%d 棋盤不變 紅車仍在1,0 黑卒仍翻開 reason=%s" % [sess.skills.undo_uses_left, str(result.get("reason", ""))])
	return true

func _test_own_flip_in_pair() -> bool:
	var sess := _pvai()
	var board: MangqiBoard = sess.rules.board
	board.set_piece(2, 2, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(7, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	if not sess.try_player_move(MangqiMove.new(2, 2, 2, 2, true, false)):
		_fail("own flip")
		return false
	if sess.rules.board.get_piece(2, 2) == null or not sess.rules.board.get_piece(2, 2).is_revealed:
		_fail("own flip did not reveal")
		return false
	if not sess.request_ai_move():
		_fail("ai move after own flip")
		return false
	if _at(sess.rules.board, 6, 3) != "黑將明":
		_fail("ai did not step, 6,3=%s" % _at(sess.rules.board, 6, 3))
		return false
	var result: Dictionary = sess.skills.try_undo_one_ply(sess)
	if result.get("ok", false) or sess.skills.undo_uses_left != 1:
		_fail("own flip in pair should refuse all: %s" % str(result))
		return false
	if "翻" not in str(result.get("reason", "")):
		_fail("own flip reason %s" % str(result))
		return false
	if _at(sess.rules.board, 6, 3) != "黑將明" or _at(sess.rules.board, 7, 3) != "-":
		_fail("refused undo still moved the opponent")
		return false
	var own: MangqiPiece = sess.rules.board.get_piece(2, 2)
	if own == null or not own.is_revealed:
		_fail("own flip was reverted alone")
		return false
	print("回棋_自己那步是翻_整次拒絕 次數未消耗=%d 沒有只撤對方 黑將仍在6,3 紅士仍翻開 reason=%s" % [sess.skills.undo_uses_left, str(result.get("reason", ""))])
	return true
