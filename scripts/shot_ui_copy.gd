## Screenshots for UI copy pass: mode select + classic/four/stack setups.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SHOT_UI_COPY_BEGIN")
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 10:
		await process_frame

	var ok: bool = home.accounts.login("uicopy", "uicopy")
	if not ok:
		ok = home.accounts.register("uicopy", "uicopy")
		if ok:
			home.accounts.login("uicopy", "uicopy")
	if not home.accounts.is_logged_in():
		home.accounts.register("uicopy2", "uicopy2")
		home.accounts.login("uicopy2", "uicopy2")
	if not home.accounts.is_logged_in():
		push_error("login failed")
		print("SHOT_UI_COPY_FAIL_LOGIN")
		quit(1)
		return

	home._refresh_auth_ui()
	home._on_start()
	for _i in 14:
		await process_frame
	if home._mode_select_panel == null or not home._mode_select_panel.visible:
		push_error("mode select not visible")
		print("SHOT_UI_COPY_FAIL_MODE")
		quit(1)
		return
	home._mode_select_panel.move_to_front()
	for _i in 6:
		await process_frame
	var p1 := abs_out.path_join("ui_copy_mode_select.png")
	_save_shot(p1)
	print("SHOT_UI_COPY_MODE ", p1)

	# Classic setup (PvAI)
	home._on_choose_classic_mode()
	for _i in 10:
		await process_frame
	# Skip character select → open setup directly
	if home._character_select_panel:
		home._character_select_panel.visible = false
	home._refresh_setup_diff_options()
	home._set_setup_mode(0)
	home._setup_panel.visible = true
	home._setup_panel.move_to_front()
	for _i in 8:
		await process_frame
	var p2 := abs_out.path_join("ui_copy_classic_setup.png")
	_save_shot(p2)
	print("SHOT_UI_COPY_CLASSIC ", p2)

	# Classic PvP
	home._set_setup_mode(1)
	for _i in 8:
		await process_frame
	var p3 := abs_out.path_join("ui_copy_classic_pvp.png")
	_save_shot(p3)
	print("SHOT_UI_COPY_CLASSIC_PVP ", p3)

	home._setup_panel.visible = false

	# Four setup
	if home._mode_select_panel:
		home._mode_select_panel.visible = false
	home._four_setup_error.text = ""
	home._refresh_four_diff_options()
	home._set_four_setup_mode(0)
	home._four_setup_panel.visible = true
	home._four_setup_panel.move_to_front()
	for _i in 8:
		await process_frame
	var p4 := abs_out.path_join("ui_copy_four_setup.png")
	_save_shot(p4)
	print("SHOT_UI_COPY_FOUR ", p4)
	home._four_setup_panel.visible = false

	# Stack setup
	home._set_stack_setup_mode(0)
	home._stack_setup_panel.visible = true
	home._stack_setup_panel.move_to_front()
	for _i in 8:
		await process_frame
	var p5 := abs_out.path_join("ui_copy_stack_setup.png")
	_save_shot(p5)
	print("SHOT_UI_COPY_STACK ", p5)

	print("SHOT_UI_COPY_OK")
	quit(0)

func _save_shot(path: String) -> void:
	var tex = root.get_viewport().get_texture()
	var img = tex.get_image()
	img.save_png(path)
