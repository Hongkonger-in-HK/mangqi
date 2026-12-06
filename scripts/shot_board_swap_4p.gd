## Screenshots: official 4p chuhe/hanjie boards (2026-11-09).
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
	await _shot(abs_out, "楚河", "board_swap_4p_chuhe_20261109.png")
	await _shot(abs_out, "漢界", "board_swap_4p_hanjie_20261109.png")
	# Also keep brief-compat aliases
	await _shot(abs_out, "楚河", "board_swap_four_chuhe_20261109.png")
	await _shot(abs_out, "漢界", "board_swap_four_hanjie_20261109.png")
	print("SHOT_BOARD_SWAP_4P_OK")
	quit(0)

func _clear_root() -> void:
	for c in get_root().get_children():
		c.queue_free()
	for _i in 4:
		await process_frame

func _shot(abs_out: String, label: String, filename: String) -> void:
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
	if ui._board != null:
		ui._board.set_river_divider(true, label)
	if ui._status != null:
		ui._status.text = "四人｜正式稿 %s｜Gemini-board-4p" % label
	for _k in 12:
		await process_frame
	var path := abs_out.path_join(filename)
	get_root().get_viewport().get_texture().get_image().save_png(path)
	print("SHOT_4P ", label, " ", path)
