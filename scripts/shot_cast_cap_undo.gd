## Screenshots: 四人選角統一尺寸、吃子列交叉、四人回棋成功。
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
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

	# --- 1) Four cast select (unified card sizes) ---
	home._on_start()
	for _i in 4:
		await process_frame
	home._on_choose_four_mode()
	for _i in 4:
		await process_frame
	home._set_four_setup_mode(0)  # PvAI
	# Start triggers cast overlay
	home._four_cast_level = MangqiFourMatchSession.AiLevel.EASY
	home._four_cast_mode = MangqiFourMatchSession.Mode.PVAI
	home._four_cast_player_b = ""
	home._begin_four_cast(MangqiFourMatchSession.AiLevel.EASY, MangqiFourMatchSession.Mode.PVAI, "")
	for _i in 10:
		await process_frame
	if home._four_cast_panel == null or not home._four_cast_panel.visible:
		print("SHOT_FAIL_CAST")
		quit(1)
		return
	await _save(abs_out.path_join("four_cast_unified.png"))
	print("SAVED four_cast_unified.png")

	# Finish cast with distinct ids (player picks LONGGE left for undo later)
	home._four_cast_ids = [
		MangqiCornerCast.Id.LONGGE,
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.LETIAN,
	]
	home._finish_four_cast()
	for _i in 14:
		await process_frame
	var fui: Control = home._four_match_ui
	if fui == null or not fui.visible:
		print("SHOT_FAIL_FOUR_MATCH")
		quit(1)
		return
	if fui._ai_timer:
		fui._ai_timer.stop()

	# --- 2) Captured tray with crosses (force captures on board) ---
	var sess: MangqiFourMatchSession = fui.session
	var board: MangqiBoard = sess.rules.board
	board.clear()
	sess.rules.colors_assigned = true
	sess.rules.player_color = MangqiPiece.ColorSide.RED
	sess.rules.opponent_color = MangqiPiece.ColorSide.BLACK
	sess.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	# Place most pieces; leave several "captured" (missing from board)
	# Red: missing 車×1, 卒×2; Black: missing 馬×1, 炮×1
	var place := func(x: int, y: int, t: int, col: int) -> void:
		board.set_piece(x, y, MangqiPiece.new(t, col, true))
	# Fill board sparsely with remaining roster so tray shows crosses
	# Simpler: start from full setup then mark captures by removing
	board.setup_initial()
	# Reveal and remove some pieces (= captured)
	var removed := 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null:
				continue
			p.is_revealed = true
			# Capture a few of each color
			if removed < 6 and (
				(p.color == MangqiPiece.ColorSide.RED and p.type == MangqiPiece.Type.SOLDIER and removed < 3)
				or (p.color == MangqiPiece.ColorSide.BLACK and p.type == MangqiPiece.Type.CHARIOT and removed < 5)
				or (p.color == MangqiPiece.ColorSide.RED and p.type == MangqiPiece.Type.HORSE)
			):
				p.is_on_board = false
				board.set_piece(x, y, null)
				removed += 1
	fui._refresh()
	for _i in 6:
		await process_frame
	await _save(abs_out.path_join("four_captured_cross.png"))
	print("SAVED four_captured_cross.png removed=", removed)

	# Also classic captured tray shot
	home._four_match_ui.visible = false
	home._select_character(MangqiCornerCast.Id.LONGGE)
	home._open_match_configured(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI, "")
	for _i in 12:
		await process_frame
	var mui: Control = home._match_ui
	if mui and mui._ai_timer:
		mui._ai_timer.stop()
	if mui:
		var b2: MangqiBoard = mui.session.rules.board
		b2.setup_initial()
		var rm2 := 0
		for x2 in MangqiBoard.WIDTH:
			for y2 in MangqiBoard.HEIGHT:
				var p2: MangqiPiece = b2.get_piece(x2, y2)
				if p2 == null:
					continue
				p2.is_revealed = true
				if rm2 < 5 and p2.type == MangqiPiece.Type.SOLDIER:
					p2.is_on_board = false
					b2.set_piece(x2, y2, null)
					rm2 += 1
		mui._refresh()
		for _i in 4:
			await process_frame
		await _save(abs_out.path_join("classic_captured_cross.png"))
		print("SAVED classic_captured_cross.png")

	# --- 3) Four undo success ---
	# Re-open four with LONGGE left
	if mui:
		mui.visible = false
	home._open_four_match(
		MangqiFourMatchSession.AiLevel.EASY,
		MangqiFourMatchSession.Mode.PVP,
		"",
		[
			MangqiCornerCast.Id.LONGGE,
			MangqiCornerCast.Id.JINJIN,
			MangqiCornerCast.Id.AJI,
			MangqiCornerCast.Id.LETIAN,
		]
	)
	for _i in 14:
		await process_frame
	fui = home._four_match_ui
	if fui == null:
		print("SHOT_FAIL_UNDO_UI")
		quit(1)
		return
	if fui._ai_timer:
		fui._ai_timer.stop()
	sess = fui.session
	board = sess.rules.board
	board.clear()
	sess.rules.colors_assigned = true
	sess.rules.player_color = MangqiPiece.ColorSide.RED
	sess.rules.opponent_color = MangqiPiece.ColorSide.BLACK
	board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	board.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, true))
	sess.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	sess.rules.plies_played = 2
	sess.try_player_move(MangqiMove.new(1, 1, 1, 2, false, false))
	sess.rules.phase = MangqiFourMatchRules.Phase.OPP_LEFT
	sess.try_player_move(MangqiMove.new(2, 1, 2, 2, false, false))
	var undone: Dictionary = sess.try_active_undo()
	fui._status.text = str(undone.get("message", "已回棋"))
	fui._refresh()
	for _i in 6:
		await process_frame
	await _save(abs_out.path_join("four_undo_success.png"))
	print("SAVED four_undo_success.png undone=", undone)
	print("SHOT_CAST_CAP_UNDO_OK")
	quit(0)

func _save(path: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("SAVE ", path, " err=", err)
