## Windowed shots after a real undo and a real four-player river cross.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	get_root().size = Vector2i(1280, 800)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(Vector2i(1280, 800))
	DisplayServer.window_set_position(Vector2i(0, 0))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(home)
	for _i in 8:
		await process_frame
	var ok: bool = home.accounts.login("shotcheck", "shotcheck")
	if not ok:
		ok = home.accounts.register("shotcheck", "shotcheck")
	if not ok:
		print("SHOT_FAIL_LOGIN")
		quit(1)
		return
	home._refresh_auth_ui()
	home._select_character(MangqiCornerCast.Id.LONGGE)
	home._open_match_configured(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI, "")
	for _j in 10:
		await process_frame
	var ui: Control = home._match_ui
	if ui == null or not ui.visible:
		print("SHOT_FAIL_MATCH")
		quit(1)
		return
	ui._ai_timer.stop()
	var sess: MangqiMatchSession = ui.session
	if sess.selected_character_id != MangqiCornerCast.Id.LONGGE:
		sess.set_character(MangqiCornerCast.Id.LONGGE)
	var board: MangqiBoard = sess.rules.board
	board.clear()
	board.set_piece(4, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	board.set_piece(6, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	board.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	sess.rules.colors_assigned = true
	sess.rules.first_mover_color = MangqiPiece.ColorSide.RED
	sess.rules.side_to_move = MangqiPiece.ColorSide.RED
	sess.rules.plies_played = 4
	sess.rules._forced_outcome = MangqiWinCondition.Outcome.NONE
	sess.human_color = MangqiPiece.ColorSide.RED
	sess.ai_color = MangqiPiece.ColorSide.BLACK
	sess._ply_log = []
	if not sess.try_player_move(MangqiMove.new(4, 0, 5, 0, false, true)):
		print("SHOT_FAIL_OWN_CAP")
		quit(1)
		return
	ui._ai_timer.stop()
	if not sess.request_ai_move():
		print("SHOT_FAIL_AI")
		quit(1)
		return
	ui._ai_timer.stop()
	var undone: Dictionary = sess.skills.try_undo_one_ply(sess)
	ui._ai_timer.stop()
	if not undone.get("ok", false):
		print("SHOT_FAIL_UNDO ", undone)
		quit(1)
		return
	ui._selected = Vector2i(-1, -1)
	ui._status.text = str(undone.get("message", "已回棋"))
	ui._refresh()
	for _k in 6:
		await process_frame
	var undo_path := abs_out.path_join("undo_after_opponent.png")
	var img := await _grab()
	if img == null:
		return
	var err := img.save_png(undo_path)
	print("SAVED_UNDO ", undo_path, " err=", err, " status=", ui._status.text, " plies=", undone.get("plies", 0))

	home._show_home()
	for _h in 4:
		await process_frame
	home._on_start()
	for _a in 4:
		await process_frame
	if not home._mode_select_panel.visible:
		print("SHOT_FAIL_MODE")
		quit(1)
		return
	home._on_choose_four_mode()
	for _b in 2:
		await process_frame
	home._set_four_setup_mode(0)
	home._on_four_setup_start()
	for _c in 12:
		await process_frame
	var fui: Control = home._four_match_ui
	if fui == null or not fui.visible:
		print("SHOT_FAIL_FOUR")
		quit(1)
		return
	fui._ai_timer.stop()
	var rules: MangqiFourMatchRules = fui.session.rules
	rules.board.clear()
	rules.board.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(6, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	rules.board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 4
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_RIGHT
	rules._forced_outcome = MangqiWinCondition.Outcome.NONE
	var cross := MangqiMove.new(4, 1, 3, 1)
	if not fui.session.try_player_move(cross):
		print("SHOT_FAIL_CROSS legal=", rules.is_legal(cross))
		quit(1)
		return
	fui._selected = Vector2i(-1, -1)
	fui._status.text = "移動完成。"
	fui._after_player()
	fui._ai_timer.stop()
	for _d in 6:
		await process_frame
	var cross_path := abs_out.path_join("four_cross_after_clear.png")
	img = await _grab()
	if img == null:
		return
	err = img.save_png(cross_path)
	var landed: MangqiPiece = rules.board.get_piece(3, 1)
	print("SAVED_CROSS ", cross_path, " err=", err, " turn=", fui._turn.text, " status=", fui._status.text, " half=", rules.half_label(), " piece_at_3_1=", landed != null)
	print("SHOT_UNDO_CROSS_OK")
	quit(0)

func _grab() -> Image:
	for _i in 3:
		await process_frame
	var tex: ViewportTexture = get_root().get_viewport().get_texture()
	if tex == null:
		print("SHOT_FAIL_TEXTURE")
		quit(1)
		return null
	return tex.get_image()
