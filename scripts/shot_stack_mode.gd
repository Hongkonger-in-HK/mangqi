## Screenshot: mode select has 立體盲棋 + in-match 4×4 stacks.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SHOT_STACK_BEGIN")
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 8:
		await process_frame

	var ok: bool = home.accounts.login("stackshot", "stackshot")
	if not ok:
		ok = home.accounts.register("stackshot", "stackshot")
		if ok:
			home.accounts.login("stackshot", "stackshot")
	if not home.accounts.is_logged_in():
		ok = home.accounts.register("stackshot2", "stackshot2")
		home.accounts.login("stackshot2", "stackshot2")
	if not home.accounts.is_logged_in():
		push_error("login failed")
		print("SHOT_STACK_FAIL_LOGIN")
		quit(1)
		return

	home._refresh_auth_ui()
	home._on_start()
	for _i in 12:
		await process_frame
	if home._mode_select_panel == null or not home._mode_select_panel.visible:
		push_error("mode select not visible")
		print("SHOT_STACK_FAIL_MODE")
		quit(1)
		return
	home._mode_select_panel.move_to_front()
	for _i in 6:
		await process_frame

	if not _has_stack_label(home._mode_select_panel):
		push_error("立體入口 missing")
		print("SHOT_STACK_FAIL_TEXT")
		quit(1)
		return

	var select_path := abs_out.path_join("stack_mode_select.png")
	_save_shot(select_path)
	print("SHOT_STACK_SELECT ", select_path)

	home._on_choose_stack_mode()
	for _i in 8:
		await process_frame
	home._on_stack_setup_start()
	for _i in 20:
		await process_frame

	if home._stack_match_ui == null or not home._stack_match_ui.visible:
		push_error("stack match ui missing")
		print("SHOT_STACK_FAIL_MATCH")
		quit(1)
		return

	var match_path := abs_out.path_join("stack_match_board.png")
	_save_shot(match_path)
	print("SHOT_STACK_MATCH ", match_path)
	print("SHOT_STACK_OK")
	quit(0)

func _save_shot(path: String) -> void:
	var tex = root.get_viewport().get_texture()
	var img = tex.get_image()
	img.save_png(path)

func _has_stack_label(node: Node) -> bool:
	if node is Button and "立體盲棋" in (node as Button).text:
		return true
	if node is Label and "立體" in (node as Label).text:
		return true
	for c in node.get_children():
		if _has_stack_label(c):
			return true
	return false
