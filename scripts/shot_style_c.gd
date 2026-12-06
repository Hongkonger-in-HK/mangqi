## Capture Style C screenshots: home + match board → Docs/screenshots/style_c_*.png
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(960, 640))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	# --- Home / login ---
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(home)
	for _i in 8:
		await process_frame
	var home_path := abs_out.path_join("style_c_home.png")
	get_root().get_viewport().get_texture().get_image().save_png(home_path)
	print("SHOT_C_HOME ", home_path)
	home.queue_free()
	await process_frame
	await process_frame

	# --- Match HUD + board ---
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
	if ui._board != null:
		ui._board.set_board_color(MangqiBoard2DView.BOARD_WHITE)

	var board: MangqiBoard = ui.session.rules.board
	var revealed := 0
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and revealed < 12:
				p.is_revealed = true
				revealed += 1
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.colors_assigned = true
	ui._selected = Vector2i(0, 0)
	ui._status.text = "現代極簡｜點暗棋翻開；點己方明棋再點鄰格走／吃。"
	ui._refresh()

	for _j in 12:
		await process_frame

	var match_path := abs_out.path_join("style_c_match.png")
	get_root().get_viewport().get_texture().get_image().save_png(match_path)
	print("SHOT_C_MATCH ", match_path)

	# Dark-blank emphasis shot: mostly face-down
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var p2: MangqiPiece = board.get_piece(x, y)
			if p2 == null:
				continue
			p2.is_revealed = ((x + y) % 4 == 0)
	ui._selected = Vector2i(-1, -1)
	ui._refresh()
	for _k in 8:
		await process_frame
	var dark_path := abs_out.path_join("style_c_dark_discs.png")
	get_root().get_viewport().get_texture().get_image().save_png(dark_path)
	print("SHOT_C_DARK ", dark_path)

	var font_ok := ui._board != null and ui._board._piece_font != null
	print("PIECE_FONT_OK=", font_ok)
	print("STYLE_C_SHOTS_OK")
	if not font_ok:
		quit(1)
		return
	quit(0)
