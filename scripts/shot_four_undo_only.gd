## Clean four-undo success shot — pair undo (plies=2), PvAI, no overlay.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 8:
		await process_frame
	var ok: bool = home.accounts.login("shotcheck", "shotcheck")
	if not ok:
		ok = home.accounts.register("shotcheck", "shotcheck")
	home._refresh_auth_ui()
	home._open_four_match(
		MangqiFourMatchSession.AiLevel.EASY,
		MangqiFourMatchSession.Mode.PVAI,
		"",
		[
			MangqiCornerCast.Id.LONGGE,
			MangqiCornerCast.Id.JINJIN,
			MangqiCornerCast.Id.AJI,
			MangqiCornerCast.Id.LETIAN,
		]
	)
	for _i in 16:
		await process_frame
	var fui: Control = home._four_match_ui
	if fui == null:
		print("SHOT_FAIL")
		quit(1)
		return
	if fui._ai_timer:
		fui._ai_timer.stop()
	var sess: MangqiFourMatchSession = fui.session
	var board: MangqiBoard = sess.rules.board
	board.clear()
	sess.rules.colors_assigned = true
	sess.rules.player_color = MangqiPiece.ColorSide.RED
	sess.rules.opponent_color = MangqiPiece.ColorSide.BLACK
	board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	board.set_piece(3, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	board.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, true))
	sess.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	sess.rules.plies_played = 2
	# Bypass try_player_move seat checks — commit both plies directly.
	if not sess._commit_move(MangqiMove.new(1, 1, 1, 2, false, false)):
		print("SHOT_FAIL player commit")
		quit(1)
		return
	sess.rules.phase = MangqiFourMatchRules.Phase.OPP_LEFT
	if not sess._commit_move(MangqiMove.new(2, 1, 2, 2, false, false)):
		print("SHOT_FAIL opp commit phase=", sess.rules.phase)
		quit(1)
		return
	var undone: Dictionary = sess.try_active_undo()
	fui._status.text = str(undone.get("message", "已回棋"))
	fui._selected = Vector2i(-1, -1)
	fui._refresh()
	fui._refresh_skill_ui()
	for _i in 8:
		await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	var path := abs_out.path_join("four_undo_success.png")
	var err := img.save_png(path)
	board = sess.rules.board
	print("SAVED ", path, " err=", err, " undone=", undone)
	print("VERIFY 1,1=", board.get_piece(1,1) != null, " 1,2=", board.get_piece(1,2) != null, " 2,1=", board.get_piece(2,1) != null, " 2,2=", board.get_piece(2,2) != null)
	print("SHOT_FOUR_UNDO_OK")
	quit(0)
