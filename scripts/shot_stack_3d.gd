## Screenshot true-3D stack: before and after camera orbit.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SHOT_STACK3D_BEGIN")
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 10:
		await process_frame

	var ok: bool = home.accounts.login("stack3d", "stack3d")
	if not ok:
		ok = home.accounts.register("stack3d", "stack3d")
		if ok:
			home.accounts.login("stack3d", "stack3d")
	if not home.accounts.is_logged_in():
		home.accounts.register("stack3d2", "stack3d2")
		home.accounts.login("stack3d2", "stack3d2")
	if not home.accounts.is_logged_in():
		print("SHOT_STACK3D_FAIL_LOGIN")
		quit(1)
		return

	home._refresh_auth_ui()
	home._on_start()
	for _i in 12:
		await process_frame
	home._on_choose_stack_mode()
	for _i in 8:
		await process_frame
	home._on_stack_setup_start()
	for _i in 30:
		await process_frame

	if home._stack_match_ui == null or not home._stack_match_ui.visible:
		print("SHOT_STACK3D_FAIL_MATCH")
		quit(1)
		return

	var board = home._stack_match_ui._board
	if board == null:
		print("SHOT_STACK3D_FAIL_BOARD")
		quit(1)
		return

	# Ensure 3D class
	if not board.has_method("nudge_camera_for_shot"):
		print("SHOT_STACK3D_FAIL_NOT3D")
		quit(1)
		return

	board.reset_camera()
	for _i in 8:
		await process_frame
	var before := abs_out.path_join("stack_3d_before.png")
	_save_shot(before)
	print("SHOT_STACK3D_BEFORE ", before)

	board.nudge_camera_for_shot(1.05)
	for _i in 10:
		await process_frame
	var after := abs_out.path_join("stack_3d_after.png")
	_save_shot(after)
	print("SHOT_STACK3D_AFTER ", after)
	print("SHOT_STACK3D_OK")
	quit(0)

func _save_shot(path: String) -> void:
	var tex = root.get_viewport().get_texture()
	var img = tex.get_image()
	img.save_png(path)
