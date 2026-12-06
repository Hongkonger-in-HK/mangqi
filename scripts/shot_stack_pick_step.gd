## Screenshot stack 3D: piece selection + stronger grid after rule/UI update.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SHOT_STACK_PICK_BEGIN")
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 10:
		await process_frame

	var ok: bool = home.accounts.login("stackpick", "stackpick")
	if not ok:
		ok = home.accounts.register("stackpick", "stackpick")
		if ok:
			home.accounts.login("stackpick", "stackpick")
	if not home.accounts.is_logged_in():
		home.accounts.register("stackpick2", "stackpick2")
		home.accounts.login("stackpick2", "stackpick2")
	if not home.accounts.is_logged_in():
		print("SHOT_STACK_PICK_FAIL_LOGIN")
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
		print("SHOT_STACK_PICK_FAIL_MATCH")
		quit(1)
		return

	var match_ui = home._stack_match_ui
	var board = match_ui._board
	board.reset_camera()
	for _i in 6:
		await process_frame

	# Flip a few tops then select a revealed piece to show selection ring.
	var rules = match_ui.session.rules
	var flipped := 0
	for m in rules.get_legal_moves():
		var mv := m as MangqiStackMove
		if mv.is_flip() and flipped < 3:
			match_ui._try_move(mv)
			for _j in 4:
				await process_frame
			flipped += 1
	# Select first cell with a top
	for x in 4:
		for y in 4:
			if rules.board.top_at(x, y) != null:
				match_ui._on_cell(x, y)
				break
		if match_ui._selected.x >= 0:
			break
	for _i in 8:
		await process_frame

	var out1 := abs_out.path_join("stack_3d_piece_select.png")
	_save_shot(out1)
	print("SHOT_STACK_PICK_SELECT ", out1)

	board.nudge_camera_for_shot(0.7)
	for _i in 8:
		await process_frame
	var out2 := abs_out.path_join("stack_3d_grid_strong.png")
	_save_shot(out2)
	print("SHOT_STACK_PICK_GRID ", out2)
	print("SHOT_STACK_PICK_OK")
	quit(0)

func _save_shot(path: String) -> void:
	var tex = root.get_viewport().get_texture()
	var img = tex.get_image()
	img.save_png(path)
