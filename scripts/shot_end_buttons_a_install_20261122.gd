## Native xvfb screenshots 2026-11-22: style-A candy end buttons on HUD overlays.
## Not headless, not --quit-after, not DISPLAY=:4.
extends SceneTree

const OUT_REL := "res://Docs/screenshots/end_buttons_a_install_20261122"

func _init() -> void:
	call_deferred("_run")

func _wait(n: int = 8) -> void:
	for _i in n:
		await process_frame

func _resize(vp: Vector2i) -> void:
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

func _clear() -> void:
	for c in root.get_children():
		c.queue_free()
	await _wait(4)

func _save(name: String) -> void:
	await _wait(16)
	var abs_out := ProjectSettings.globalize_path(OUT_REL)
	DirAccess.make_dir_recursive_absolute(abs_out)
	var path := abs_out.path_join(name)
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", name, " ", img.get_width(), "x", img.get_height())

func _fill_board(ui: Control) -> void:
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
	for y2 in MangqiBoard.HEIGHT:
		for x2 in MangqiBoard.WIDTH:
			var p2: MangqiPiece = board.get_piece(x2, y2)
			if p2 != null:
				p2.is_revealed = true
	ui._selected = Vector2i(-1, -1)
	if ui.has_method("_sync_classic_trays"):
		ui._sync_classic_trays()
	if ui.has_method("_refresh_seat_chrome"):
		ui._refresh_seat_chrome()
	ui._refresh()
	if ui.get("_clock_label") != null:
		ui._clock_start_msec = Time.get_ticks_msec() - 83000
		ui._clock_running = true
		ui._refresh_clock_label()
	if ui.get("_status") != null:
		ui._status.text = ""
	if ui.has_method("_hide_warn_banner"):
		ui._hide_warn_banner()
	if ui.has_method("_close_options"):
		ui._close_options()

func _make_classic(vp: Vector2i) -> Control:
	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size = Vector2(vp)
	root.add_child(ui)
	await _wait(12)
	if ui.has_method("configure_character"):
		ui.player_b_username = "對手"
		ui.configure_character(MangqiCornerCast.Id.AJI, MangqiCornerCast.Id.JINJIN)
	ui._start_new(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVAI)
	await _wait(10)
	if ui._ai_timer:
		ui._ai_timer.stop()
	_fill_board(ui)
	await _wait(10)
	return ui

func _classic_shots(vp: Vector2i, tag: String) -> void:
	_resize(vp)
	await _wait(4)
	await _clear()
	var ui: Control = await _make_classic(vp)

	ui._overlay.show_result(MangqiEndOverlay.Kind.WIN, "你贏了！", "", true)
	await _wait(8)
	await _save("classic_win_%s.png" % tag)

	ui._overlay.show_result(MangqiEndOverlay.Kind.LOSS, "你輸了！", "", true)
	await _wait(8)
	await _save("classic_loss_%s.png" % tag)

	ui._overlay.show_result(MangqiEndOverlay.Kind.DRAW, "和棋", "", true)
	await _wait(8)
	await _save("classic_draw_%s.png" % tag)

func _four_win_shot(vp: Vector2i, tag: String) -> void:
	_resize(vp)
	await _wait(4)
	await _clear()
	var ui_script: Script = load("res://scripts/ui/four_main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size = Vector2(vp)
	root.add_child(ui)
	await _wait(12)
	ui.start_configured_match(MangqiFourMatchSession.AiLevel.EASY, MangqiFourMatchSession.Mode.PVAI)
	await _wait(12)
	if ui.get("_ai_timer") != null and ui._ai_timer:
		ui._ai_timer.stop()
	# Four always allows rematch; show a win so both candy buttons appear.
	ui._overlay.show_result(MangqiEndOverlay.Kind.WIN, "你贏了！", "", true)
	await _wait(8)
	await _save("four_win_%s.png" % tag)

func _kam_close_only_shot(vp: Vector2i, tag: String) -> void:
	_resize(vp)
	await _wait(4)
	await _clear()
	var ui_script: Script = load("res://scripts/ui/kam_main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size = Vector2(vp)
	root.add_child(ui)
	await _wait(12)
	ui.start_configured_match(MangqiKamSession.Mode.PVAI, MangqiKamSession.AiLevel.HARD)
	await _wait(12)
	if ui.get("_ai_timer") != null and ui._ai_timer:
		ui._ai_timer.stop()
	# Use the real call site so allow_rematch stays false (close only).
	ui.session.rules.outcome = MangqiWinCondition.Outcome.BLACK_WIN
	ui.session.human_color = MangqiKamPiece.ColorSide.RED
	ui._show_end_if_needed()
	await _wait(8)
	await _save("kam_loss_close_only_%s.png" % tag)

func _run() -> void:
	print("SHOT_END_BUTTONS_A_INSTALL_20261122_BEGIN")
	MangqiArtTheme.ensure_ui_font()
	await _classic_shots(Vector2i(1600, 900), "1600x900")
	await _classic_shots(Vector2i(1280, 800), "1280x800")
	await _four_win_shot(Vector2i(1600, 900), "1600x900")
	await _kam_close_only_shot(Vector2i(1600, 900), "1600x900")
	print("SHOT_END_BUTTONS_A_INSTALL_20261122_OK")
	quit(0)
