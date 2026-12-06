## Screenshots: classic + stack boards showing round hidden discs (2026-11-09).
## Stack loads live scripts by path (global class_cache currently points at bak/).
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
	await _shot_stack_direct(abs_out)
	print("SHOT_HIDDEN_DISC_ROUND_OK")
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

	var board: MangqiBoard = ui.session.rules.board
	var revealed := 0
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null:
				continue
			if (x + y * 3) % 7 == 0 and revealed < 5:
				p.is_revealed = true
				revealed += 1
			else:
				p.is_revealed = false
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.colors_assigned = true
	ui._selected = Vector2i(-1, -1)
	ui._refresh()
	ui._status.text = "暗背正圓俯視 hidden.png｜對照鄰近明子"
	for _j in 16:
		await process_frame
	var path := abs_out.path_join("hidden_disc_round_classic_20261109.png")
	get_root().get_viewport().get_texture().get_image().save_png(path)
	print("SHOT_CLASSIC ", path, " revealed=", revealed)

func _shot_stack_direct(abs_out: String) -> void:
	await _clear_root()
	# Live scripts by path — avoid bak/ class_name shadowing.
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
	label.text = "立體｜暗背正圓 piece_hidden_back.png（多數未翻）"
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
	session.start(0)  # PVAI enum 0
	# Keep almost all hidden; reveal 2 tops for contrast
	var sboard = session.rules.board
	var revealed := 0
	for x in 4:
		for y in 4:
			var top = sboard.top_at(x, y)
			if top == null:
				continue
			if revealed < 2 and (x + y) % 3 == 0:
				top.is_revealed = true
				revealed += 1
			else:
				top.is_revealed = false
	view.set_board(sboard)
	# More top-down so round silhouette reads
	if view.get("_orbit_pitch") != null:
		view._orbit_pitch = 1.25
		view._orbit_yaw = 0.25
		view._orbit_dist = 6.2
		view._update_camera()
	for _j in 20:
		await process_frame

	var path := abs_out.path_join("hidden_disc_round_stack_20261109.png")
	get_root().get_viewport().get_texture().get_image().save_png(path)
	print("SHOT_STACK ", path, " revealed=", revealed, " init_ok=", view.get("board_init_ok"))
