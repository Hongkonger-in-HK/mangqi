## Screenshots: classic Grok-flat-2b pieces + stack web pieces (2026-11-09).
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
	print("SHOT_PIECE_GROK_FLAT2B_OK")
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
			if (x + y) % 2 == 0 and revealed < 12:
				p.is_revealed = true
				revealed += 1
			else:
				p.is_revealed = false
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.colors_assigned = true
	ui._selected = Vector2i(-1, -1)
	ui._refresh()
	ui._status.text = "Grok-flat-2b｜平面正圓俯視｜字形鎖帥仕相／將士象"
	for _j in 16:
		await process_frame
	var path := abs_out.path_join("piece_grok_flat2b_classic_20261109.png")
	get_root().get_viewport().get_texture().get_image().save_png(path)
	print("SHOT_CLASSIC ", path)

func _shot_stack(abs_out: String) -> void:
	await _clear_root()
	var board_view_script: Script = load("res://scripts/ui/stack_board_view.gd")
	var session_script: Script = load("res://scripts/stack/stack_session.gd")
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.07, 0.06)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var label := Label.new()
	label.text = "立體｜web 棋子（還原 _pre_gemini）｜非 Gemini-3d"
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
	# reveal a few for web face visibility
	if session.rules != null and session.rules.board != null:
		var b = session.rules.board
		# best-effort flip if API exists
		if view.has_method("_update_camera"):
			pass
	if view.get("_orbit_pitch") != null:
		view._orbit_pitch = 1.05
		view._orbit_yaw = 0.35
		view._orbit_dist = 6.5
		view._update_camera()
	for _j in 24:
		await process_frame
	var path := abs_out.path_join("piece_grok_flat2b_stack_20261109.png")
	get_root().get_viewport().get_texture().get_image().save_png(path)
	print("SHOT_STACK ", path, " init_ok=", view.get("board_init_ok"))
