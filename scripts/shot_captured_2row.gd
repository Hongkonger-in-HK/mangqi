## Screenshots: classic + four captured tray as 2×8 red / 2×8 black with crosses.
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

	# --- Classic with crosses ---
	home._select_character(MangqiCornerCast.Id.JINJIN)
	home._open_match_configured(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI, "")
	for _i in 14:
		await process_frame
	var mui: Control = home._match_ui
	if mui == null:
		print("SHOT_FAIL_CLASSIC")
		quit(1)
		return
	if mui._ai_timer:
		mui._ai_timer.stop()
	_force_partial_captures(mui.session.rules.board)
	mui._refresh()
	for _i in 6:
		await process_frame
	await _save(abs_out.path_join("classic_captured_2row.png"))
	print("SAVED classic_captured_2row.png")

	# --- Four with crosses ---
	mui.visible = false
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
		print("SHOT_FAIL_FOUR")
		quit(1)
		return
	if fui._ai_timer:
		fui._ai_timer.stop()
	_force_partial_captures(fui.session.rules.board)
	fui.session.rules.colors_assigned = true
	fui.session.rules.player_color = MangqiPiece.ColorSide.RED
	fui.session.rules.opponent_color = MangqiPiece.ColorSide.BLACK
	fui._refresh()
	for _i in 6:
		await process_frame
	await _save(abs_out.path_join("four_captured_2row.png"))
	print("SAVED four_captured_2row.png")
	print("SHOT_CAPTURED_2ROW_OK")
	quit(0)

func _force_partial_captures(board: MangqiBoard) -> void:
	board.setup_initial()
	var removed := 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null:
				continue
			p.is_revealed = true
			# Cross a mix so both sides show X clearly.
			if removed < 8 and (
				(p.color == MangqiPiece.ColorSide.RED and p.type == MangqiPiece.Type.SOLDIER and removed < 3)
				or (p.color == MangqiPiece.ColorSide.BLACK and p.type == MangqiPiece.Type.HORSE)
				or (p.color == MangqiPiece.ColorSide.RED and p.type == MangqiPiece.Type.CHARIOT and removed < 5)
				or (p.color == MangqiPiece.ColorSide.BLACK and p.type == MangqiPiece.Type.SOLDIER and removed < 8)
			):
				p.is_on_board = false
				board.set_piece(x, y, null)
				removed += 1

func _save(path: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("SAVE ", path, " err=", err)
