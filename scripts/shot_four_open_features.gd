## Windowed shots: four cast select + colour after first flip. Not headless.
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
	home._on_start()
	for _j in 4:
		await process_frame
	home._on_choose_four_mode()
	for _k in 2:
		await process_frame
	home._set_four_setup_mode(0)
	home._on_four_setup_start()
	for _n in 4:
		await process_frame
	if home._four_cast_panel == null or not home._four_cast_panel.visible:
		print("SHOT_FAIL_CAST visible")
		quit(1)
		return
	print("CAST_STEP0 ", home._four_cast_title.text)
	home._four_cast_choose(MangqiCornerCast.Id.JINJIN)
	for _w in 8:
		await process_frame
	print("CAST_TITLE ", home._four_cast_title.text)
	print("CAST_NOTE ", home._four_cast_note.text)
	print("CAST_IDS ", home._four_cast_ids)
	var btn_bits: Array = []
	for c in home._four_cast_grid.get_children():
		if c is Button:
			btn_bits.append("%s disabled=%s" % [str(c.text).replace("\n", "/"), str(c.disabled)])
	print("CAST_BTNS ", " || ".join(btn_bits))
	if "右半" not in home._four_cast_title.text:
		print("SHOT_FAIL_NOT_RIGHT_SELECT")
		quit(1)
		return
	if home._four_cast_note.text.find("AI 選了") < 0:
		print("SHOT_FAIL_AI_NOTE")
		quit(1)
		return
	var disabled_n := 0
	for c2 in home._four_cast_grid.get_children():
		if c2 is Button and c2.disabled:
			disabled_n += 1
	if disabled_n < 2:
		print("SHOT_FAIL_TAKEN ", disabled_n)
		quit(1)
		return
	var img := await _grab()
	var path1 := abs_out.path_join("four_cast_select.png")
	var err := img.save_png(path1)
	print("SAVED_CAST ", path1, " err=", err, " size=", img.get_size())

	# Player picks 樂天 for the right half; AI takes the last corner and the match starts.
	home._four_cast_choose(MangqiCornerCast.Id.LETIAN)
	for _p in 12:
		await process_frame
	if home._four_match_ui == null or not home._four_match_ui.visible:
		print("SHOT_FAIL_MATCH step=", home._four_cast_step, " err=", home._four_cast_error.text)
		quit(1)
		return
	var ui: Control = home._four_match_ui
	if ui._ai_timer:
		ui._ai_timer.stop()
	var flip: MangqiMove = null
	for x in [0, 1, 2, 3]:
		for y in MangqiBoard.HEIGHT:
			var piece: MangqiPiece = ui.session.rules.board.get_piece(x, y)
			if piece != null and not piece.is_revealed and int(piece.color) == MangqiPiece.ColorSide.RED:
				flip = MangqiMove.new(x, y, x, y, true)
				break
		if flip != null:
			break
	if flip == null or not ui.session.try_player_move(flip):
		print("SHOT_FAIL_FLIP")
		quit(1)
		return
	ui._selected = Vector2i(-1, -1)
	if ui._ai_timer:
		ui._ai_timer.stop()
	ui._refresh()
	ui._status.text = "翻開！%s" % ui.session.color_status_text()
	for _q in 6:
		await process_frame
	print("COLOR ", ui._color.text, " TURN ", ui._turn.text, " STATUS ", ui._status.text, " CHIP ", ui._cast_chip.text)
	if "紅" not in ui._color.text and "黑" not in ui._color.text:
		print("SHOT_FAIL_COLOR")
		quit(1)
		return
	img = await _grab()
	var path2 := abs_out.path_join("four_color_after_flip.png")
	err = img.save_png(path2)
	print("SAVED_COLOR ", path2, " err=", err, " color=", ui._color.text)
	print("SHOT_FOUR_OPEN_OK")
	quit(0)

func _grab() -> Image:
	for _i in 3:
		await process_frame
	var tex: ViewportTexture = get_root().get_viewport().get_texture()
	return tex.get_image()
