## Screenshots: classic Gemini-4 HUD visual-match v6 (do not overwrite v1/v2/v3/v4/v5 files).
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)
	await _shot_at(abs_out, Vector2i(1600, 900), "v6")
	await _shot_at(abs_out, Vector2i(1280, 800), "v6_1280x800")
	print("SHOT_CLASSIC_HUD_GEMINI4_V6_OK")
	quit(0)


func _resize_window(vp: Vector2i) -> void:
	var win := root as Window
	if win:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		win.content_scale_size = Vector2i(0, 0)
		win.size = vp
	root.size = vp
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(vp)
	DisplayServer.window_set_position(Vector2i(0, 0))


func _shot_at(abs_out: String, vp: Vector2i, tag: String) -> void:
	_resize_window(vp)
	await _shot(abs_out, false, tag, vp)
	await _shot(abs_out, true, tag, vp)

func _clear_root() -> void:
	for c in root.get_children():
		c.queue_free()
	for _i in 4:
		await process_frame

func _fill_trays(ui: Control) -> void:
	# Assign colours and remove some pieces so 5×3 trays show lishu + empty slots.
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.colors_assigned = true
	ui.session.rules.first_mover_color = MangqiPiece.ColorSide.RED
	ui.session.rules.side_to_move = MangqiPiece.ColorSide.RED
	var board: MangqiBoard = ui.session.rules.board
	var removed_black := 0
	var removed_red := 0
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null:
				continue
			if int(p.color) == int(MangqiPiece.ColorSide.BLACK) and removed_black < 11:
				board.set_piece(x, y, null)
				removed_black += 1
			elif int(p.color) == int(MangqiPiece.ColorSide.RED) and removed_red < 7:
				board.set_piece(x, y, null)
				removed_red += 1
	# Reveal remaining so the board is not a wall of hidden discs.
	for y2 in MangqiBoard.HEIGHT:
		for x2 in MangqiBoard.WIDTH:
			var p2: MangqiPiece = board.get_piece(x2, y2)
			if p2 != null:
				p2.is_revealed = true
	ui._selected = Vector2i(-1, -1)
	ui._sync_classic_trays()
	ui._refresh_seat_chrome()
	ui._refresh()

func _shot(abs_out: String, options_open: bool, tag: String = "v6", vp: Vector2i = Vector2i(1600, 900)) -> void:
	await _clear_root()
	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size = Vector2(vp)
	root.add_child(ui)
	for _i in 12:
		await process_frame
	# 阿雞 vs 金金 — locked D0 Grok-1 busts via classic_hud_busts only (login/home untouched).
	ui.player_b_username = "對手"
	ui.configure_character(MangqiCornerCast.Id.AJI, MangqiCornerCast.Id.JINJIN)
	ui._start_new(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVP)
	for _j in 8:
		await process_frame
	_fill_trays(ui)
	# Count-up clock showing MM:SS clearly (01:23 is the documented format example).
	ui._clock_start_msec = Time.get_ticks_msec() - 83000
	ui._clock_running = true
	ui._refresh_clock_label()
	ui._status.text = ""
	ui._hide_warn_banner()
	if options_open:
		ui._open_options()
	else:
		ui._close_options()
	for _k in 16:
		await process_frame
	var fname := "classic_hud_gemini4_options_open_%s_20261110.png" % tag if options_open else "classic_hud_gemini4_overview_%s_20261110.png" % tag
	var path := abs_out.path_join(fname)
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", fname, " ", path, " size=", img.get_width(), "x", img.get_height(), " clock=", ui._clock_label.text, " options=", options_open)
