## Screenshots: classic board + top-down lishu on a dark background (2026-11-10).
## Classic only — does not open stack / four-player views.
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
	await _shot_classic(abs_out, "mixed")
	await _shot_classic(abs_out, "hidden")
	print("SHOT_CLASSIC_GEMINI_ALIGN_OK")
	quit(0)

func _clear_root() -> void:
	for c in get_root().get_children():
		c.queue_free()
	for _i in 4:
		await process_frame

func _shot_classic(abs_out: String, kind: String) -> void:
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
			if kind == "hidden":
				p.is_revealed = false
			else:
				# alternate so face + hidden sit together
				if (x + y) % 2 == 0 and revealed < 16:
					p.is_revealed = true
					revealed += 1
				else:
					p.is_revealed = false
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.colors_assigned = true
	ui._selected = Vector2i(-1, -1)
	ui._refresh()
	if kind == "hidden":
		ui._status.text = "經典頂視｜滿盤暗背 hidden.png｜圓外透明"
	else:
		ui._status.text = "經典頂視｜明／暗並排同徑｜字形鎖帥仕相兵／將士象卒"
	for _j in 16:
		await process_frame
	var fname := "classic_gemini_align_board_20261110.png" if kind == "mixed" else "classic_gemini_align_hiddenboard_20261110.png"
	var path := abs_out.path_join(fname)
	get_root().get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", kind, " ", path, " revealed=", revealed)
