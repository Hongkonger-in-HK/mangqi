## Capture polished 2D board screenshot → Docs/screenshots/board_polished.png
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(960, 640))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(ui)
	get_root().add_child(root)

	for _i in 6:
		await process_frame

	ui._start_new(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	await process_frame

	# Prefer light-wood so frame + polish read clearly in the shot.
	if ui._board != null:
		ui._board.set_board_color(MangqiBoard2DView.BOARD_LIGHT_WOOD)

	var board: MangqiBoard = ui.session.rules.board
	var revealed := 0
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and revealed < 10:
				p.is_revealed = true
				revealed += 1
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.colors_assigned = true
	ui._selected = Vector2i(0, 0)
	ui._refresh()

	for _j in 10:
		await process_frame

	var path := abs_out.path_join("board_polished.png")
	var img: Image = get_root().get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT_POLISHED ", path)

	# Sanity: piece font loaded
	var font_ok := ui._board != null and ui._board._piece_font != null
	print("PIECE_FONT_OK=", font_ok)
	if not font_ok:
		push_error("PIECE_FONT_MISSING")
		quit(1)
		return
	quit(0)
