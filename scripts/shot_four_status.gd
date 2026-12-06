## Windowed shots: four-mode status line follows half (left opening / right after two plies).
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
	ui._refresh()
	print("LEFT turn=", ui._turn.text, " status=", ui._status.text, " half=", rules.half_label(), " phase=", rules.phase)
	if rules.current_half() != MangqiFourMatchRules.Half.LEFT:
		print("SHOT_FAIL_NOT_LEFT")
		quit(1)
		return
	if "左半" not in ui._turn.text:
		print("SHOT_FAIL_LEFT_TEXT turn=", ui._turn.text, " status=", ui._status.text)
		quit(1)
		return
	# Teaching「請翻棋」prompts were removed; opening status may be empty.
	if ui._status.text.startswith("請"):
		print("SHOT_FAIL_LEFT_TEACHING_STATUS status=", ui._status.text)
		quit(1)
		return
	var left_path := abs_out.path_join("four_status_left.png")
	var img := await _grab()
	var err := img.save_png(left_path)
	print("SAVED_LEFT ", left_path, " err=", err)

	# Advance left half: player flip + AI move → player right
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
	ui._ai_timer.stop()
	if not ui.session.request_ai_move():
		print("SHOT_FAIL_AI_MOVE")
		quit(1)
		return
	ui._refresh()
	ui._ai_timer.stop()
	print("RIGHT turn=", ui._turn.text, " status=", ui._status.text, " half=", rules.half_label(), " phase=", rules.phase, " plies=", rules.plies_played)
	if rules.current_half() != MangqiFourMatchRules.Half.RIGHT:
		print("SHOT_FAIL_NOT_RIGHT phase=", rules.phase)
		quit(1)
		return
	if "右半" not in ui._turn.text:
		print("SHOT_FAIL_RIGHT_TEXT turn=", ui._turn.text, " status=", ui._status.text)
		quit(1)
		return
	if ui._status.text.startswith("請"):
		print("SHOT_FAIL_RIGHT_TEACHING_STATUS status=", ui._status.text)
		quit(1)
		return
	for _w in 4:
		await process_frame
	var right_path := abs_out.path_join("four_status_right.png")
	img = await _grab()
	err = img.save_png(right_path)
	print("SAVED_RIGHT ", right_path, " err=", err, " status=", ui._status.text, " turn=", ui._turn.text)
	print("SHOT_STATUS_OK")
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
