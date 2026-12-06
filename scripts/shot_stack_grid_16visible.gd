## Screenshot stack 3D: countable 16 cells (wood_only + programmatic grid overlay).
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SHOT_STACK_16VISIBLE_BEGIN")
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 10:
		await process_frame

	var ok: bool = home.accounts.login("stack16v", "stack16v")
	if not ok:
		ok = home.accounts.register("stack16v", "stack16v")
		if ok:
			home.accounts.login("stack16v", "stack16v")
	if not home.accounts.is_logged_in():
		home.accounts.register("stack16vb", "stack16vb")
		home.accounts.login("stack16vb", "stack16vb")
	if not home.accounts.is_logged_in():
		print("SHOT_STACK_16VISIBLE_FAIL_LOGIN")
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
		print("SHOT_STACK_16VISIBLE_FAIL_MATCH")
		quit(1)
		return

	var board = home._stack_match_ui._board
	if board == null:
		print("SHOT_STACK_16VISIBLE_FAIL_BOARD")
		quit(1)
		return
	if board.has_method("reset_camera"):
		board.reset_camera()
	# Higher / closer so 16 cells are obvious
	if "_orbit_pitch" in board:
		board._orbit_pitch = 1.15
		board._orbit_dist = 6.4
		board._orbit_yaw = 0.28
		board._update_camera()
	for _i in 20:
		await process_frame

	var h_n := 0
	var v_n := 0
	if "_h_lines" in board:
		h_n = board._h_lines.size()
	if "_v_lines" in board:
		v_n = board._v_lines.size()
	var grid_kids := 0
	if "_grid_root" in board and board._grid_root != null:
		grid_kids = board._grid_root.get_child_count()
	print("LAYOUT_LINES h=", h_n, " v=", v_n, " grid_meshes=", grid_kids)
	print("WOOD_TEX ", board._tex_board.resource_path if board._tex_board != null else "null")

	var out := abs_out.path_join("stack_3d_grid_16visible.png")
	var tex = root.get_viewport().get_texture()
	var img = tex.get_image()
	img.save_png(out)
	print("SHOT_STACK_16VISIBLE_OK ", out)
	quit(0)
