## Screenshot: classic board mostly face-down to show lighter hidden.png wood.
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

	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(ui)
	for _i in 8:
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
			# Sparse faces so dark discs dominate (new lighter wood).
			if (x + y * 3) % 5 == 0 and revealed < 6:
				p.is_revealed = true
				revealed += 1
			else:
				p.is_revealed = false
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.colors_assigned = true
	ui._selected = Vector2i(-1, -1)
	ui._refresh()
	ui._status.text = "暗子：較淺均勻木底 hidden.png｜正面 14 未改"

	for _j in 12:
		await process_frame

	# Assert board loads hidden.png for dark cells
	var hidden_path := "res://assets/pieces/lishu/hidden.png"
	if not ResourceLoader.exists(hidden_path) and not FileAccess.file_exists(
		ProjectSettings.globalize_path(hidden_path)
	):
		push_error("FAIL: hidden.png missing")
		quit(1)
		return
	# Spot-check _face_path for a revealed general still maps to red-shi / black-jiang
	if ui._board != null:
		var sample := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true)
		var fp: String = ui._board._face_path(sample)
		if not fp.ends_with("red-shi.png"):
			push_error("FAIL: red GENERAL face path changed got %s" % fp)
			quit(1)
			return
		print("FACE_PATH_OK ", fp)

	var path := abs_out.path_join("pieces_hidden_lighter.png")
	var img: Image = get_root().get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("SHOT_HIDDEN_LIGHTER ", path, " err=", err, " revealed=", revealed)
	print("SHOT_HIDDEN_LIGHTER_OK")
	quit(0)
