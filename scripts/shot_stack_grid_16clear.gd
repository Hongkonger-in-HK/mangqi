## Screenshot stack 3D: clear countable 16 cells + pieces on cell centers.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SHOT_STACK_16CLEAR_BEGIN")
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 10:
		await process_frame

	var ok: bool = home.accounts.login("stack16", "stack16")
	if not ok:
		ok = home.accounts.register("stack16", "stack16")
		if ok:
			home.accounts.login("stack16", "stack16")
	if not home.accounts.is_logged_in():
		home.accounts.register("stack16b", "stack16b")
		home.accounts.login("stack16b", "stack16b")
	if not home.accounts.is_logged_in():
		print("SHOT_STACK_16CLEAR_FAIL_LOGIN")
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
	for _i in 40:
		await process_frame

	if home._stack_match_ui == null or not home._stack_match_ui.visible:
		print("SHOT_STACK_16CLEAR_FAIL_MATCH")
		quit(1)
		return

	var board = home._stack_match_ui._board
	if board == null:
		print("SHOT_STACK_16CLEAR_FAIL_BOARD")
		quit(1)
		return
	if board.has_method("reset_camera"):
		board.reset_camera()
	# Slightly higher / closer so 16 cells + centers are obvious
	if "_orbit_pitch" in board:
		board._orbit_pitch = 1.12
		board._orbit_dist = 6.6
		board._orbit_yaw = 0.35
		board._update_camera()
	for _i in 16:
		await process_frame

	var out := abs_out.path_join("stack_3d_grid_16clear.png")
	var tex = root.get_viewport().get_texture()
	var img = tex.get_image()
	img.save_png(out)
	print("SHOT_STACK_16CLEAR_OK ", out)
	print("BOARD_MARGIN_CHECK ", board.BOARD_MARGIN if "BOARD_MARGIN" in board else "?")
	quit(0)
