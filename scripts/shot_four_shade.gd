## Windowed shots of the four-mode inactive-half shade (not headless).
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
	for _i in 6:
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
	if not home._mode_select_panel.visible:
		print("SHOT_FAIL_MODE")
		quit(1)
		return
	home._on_choose_four_mode()
	for _k in 2:
		await process_frame
	home._set_four_setup_mode(0)
	home._on_four_setup_start()
	for _n in 12:
		await process_frame
	if home._four_match_ui == null or not home._four_match_ui.visible:
		print("SHOT_FAIL_FOUR")
		quit(1)
		return
	var ui: Control = home._four_match_ui
	ui._ai_timer.stop()
	var rules: MangqiFourMatchRules = ui.session.rules
	print("OPEN phase=", rules.phase, " half=", rules.current_half(), " label=", rules.half_label(), " divider=", rules.divider_label)
	if rules.current_half() != MangqiFourMatchRules.Half.LEFT:
		print("SHOT_FAIL_NOT_LEFT_OPEN")
		quit(1)
		return
	ui._refresh()
	var left_path := abs_out.path_join("four_shade_left.png")
	var img := await _grab()
	var err := img.save_png(left_path)
	_print_shades(ui, "LEFT_PHASE")
	print("SAVED_LEFT ", left_path, " err=", err, " img=", img.get_width(), "x", img.get_height())

	var legal: Array = rules.get_legal_moves()
	if legal.is_empty():
		print("SHOT_FAIL_NO_LEGAL")
		quit(1)
		return
	var mv: MangqiMove = legal[0]
	if not ui.session.try_player_move(mv):
		print("SHOT_FAIL_PLAYER_MOVE")
		quit(1)
		return
	ui._selected = Vector2i(-1, -1)
	ui._refresh()
	ui._ai_timer.stop()
	print("AFTER_PLAYER phase=", rules.phase, " half=", rules.current_half(), " plies=", rules.plies_played)
	if rules.current_half() != MangqiFourMatchRules.Half.LEFT:
		print("SHOT_FAIL_STILL_LEFT")
		quit(1)
		return
	if not ui.session.request_ai_move():
		print("SHOT_FAIL_AI_MOVE")
		quit(1)
		return
	ui._refresh()
	ui._ai_timer.stop()
	print("AFTER_AI phase=", rules.phase, " half=", rules.current_half(), " plies=", rules.plies_played, " passes=", rules.last_pass_count)
	if rules.current_half() != MangqiFourMatchRules.Half.RIGHT:
		print("SHOT_FAIL_NOT_RIGHT")
		quit(1)
		return
	for _w in 4:
		await process_frame
	var right_path := abs_out.path_join("four_shade_right.png")
	img = await _grab()
	err = img.save_png(right_path)
	_print_shades(ui, "RIGHT_PHASE")
	print("SAVED_RIGHT ", right_path, " err=", err, " img=", img.get_width(), "x", img.get_height())
	print("SHOT_SHADE_OK")
	quit(0)

func _grab() -> Image:
	for _i in 3:
		await process_frame
	var tex: ViewportTexture = get_root().get_viewport().get_texture()
	if tex == null:
		push_error("viewport texture null")
		print("SHOT_FAIL_TEXTURE")
		quit(1)
		return null
	return tex.get_image()

func _print_shades(ui: Control, tag: String) -> void:
	var board: MangqiBoard2DView = ui._board
	var sl: ColorRect = board._shade_left
	var sr: ColorRect = board._shade_right
	print(tag, " river=", board._river_enabled, " blind_on=", board._four_blind_enabled, " left_active=", board._four_blind_left_active)
	_print_one("LEFT_SHADE", sl)
	_print_one("RIGHT_SHADE", sr)

func _print_one(name: String, rect: ColorRect) -> void:
	if rect == null:
		print(name, " NULL")
		return
	var g: Rect2 = rect.get_global_rect()
	print(name, " vis=", rect.visible, " mouse=", rect.mouse_filter, " color=", rect.color, " rect=", g, " z=", rect.z_index, " parent=", rect.get_parent().name if rect.get_parent() else "none")
