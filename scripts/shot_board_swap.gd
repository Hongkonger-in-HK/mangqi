## Screenshots for board asset swap 2026-11-09.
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

	await _shot_classic(abs_out)
	await _shot_stack(abs_out)
	await _shot_kam(abs_out)
	await _shot_four(abs_out, "楚河", "board_swap_four_chuhe_20261109.png")
	await _shot_four(abs_out, "漢界", "board_swap_four_hanjie_20261109.png")
	print("SHOT_BOARD_SWAP_OK")
	quit(0)

func _clear_root() -> void:
	for c in get_root().get_children():
		c.queue_free()
	for _i in 4:
		await process_frame

func _shot_classic(abs_out: String) -> void:
	await _clear_root()
	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(ui)
	for _i in 10:
		await process_frame
	ui._start_new(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVAI)
	await process_frame
	if ui._board != null:
		ui._board.set_board_color(MangqiBoard2DView.BOARD_LIGHT_WOOD)
	ui._status.text = "經典棋盤換檔｜Gemini-board-flat-1｜無楚河漢界"
	for _j in 16:
		await process_frame
	var path := abs_out.path_join("board_swap_classic_20261109.png")
	get_root().get_viewport().get_texture().get_image().save_png(path)
	print("SHOT_CLASSIC ", path)

func _shot_stack(abs_out: String) -> void:
	await _clear_root()
	var board_view_script: Script = load("res://scripts/ui/stack_board_view.gd")
	var session_script: Script = load("res://scripts/stack/stack_session.gd")
	if board_view_script == null or session_script == null:
		push_error("FAIL load stack scripts")
		print("SHOT_STACK_FAIL_LOAD")
		return
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.07, 0.06)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var label := Label.new()
	label.text = "立體棋盤換檔｜Gemini-board-3d-1 wood_only"
	label.position = Vector2(16, 10)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.95, 0.88, 0.7))
	root.add_child(label)
	var view: SubViewportContainer = board_view_script.new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.offset_top = 40
	view.offset_left = 10
	view.offset_right = -10
	view.offset_bottom = -10
	root.add_child(view)
	for _i in 20:
		await process_frame
	var session = session_script.new()
	session.start(0)
	view.set_board(session.rules.board)
	if view.get("_orbit_pitch") != null:
		view._orbit_pitch = 1.05
		view._orbit_yaw = 0.35
		view._orbit_dist = 6.5
		view._update_camera()
	for _j in 20:
		await process_frame
	var path := abs_out.path_join("board_swap_stack_20261109.png")
	get_root().get_viewport().get_texture().get_image().save_png(path)
	print("SHOT_STACK ", path, " init_ok=", view.get("board_init_ok"))

func _shot_kam(abs_out: String) -> void:
	await _clear_root()
	var ui_script: Script = load("res://scripts/ui/kam_main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(ui)
	for _i in 12:
		await process_frame
	ui.start_configured_match(MangqiKamSession.Mode.PVAI, MangqiKamSession.AiLevel.EASY, "")
	for _j in 16:
		await process_frame
	if ui._status != null:
		ui._status.text = "冚棋程式盤｜淺木無楚河漢界"
	for _k in 8:
		await process_frame
	var path := abs_out.path_join("board_swap_kam_20261109.png")
	get_root().get_viewport().get_texture().get_image().save_png(path)
	print("SHOT_KAM ", path)

func _shot_four(abs_out: String, label: String, filename: String) -> void:
	await _clear_root()
	var ui_script: Script = load("res://scripts/ui/four_main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(ui)
	for _i in 8:
		await process_frame
	ui.start_configured_match(MangqiFourMatchSession.AiLevel.EASY, MangqiFourMatchSession.Mode.PVAI)
	for _j in 10:
		await process_frame
	# Force river label art if session rolled the other one.
	if ui._board != null:
		ui._board.set_river_divider(true, label)
	if ui.get("_status") != null:
		ui._status.text = "四人｜%s 淺木換檔" % label
	for _k in 12:
		await process_frame
	var path := abs_out.path_join(filename)
	get_root().get_viewport().get_texture().get_image().save_png(path)
	print("SHOT_FOUR ", label, " ", path)
