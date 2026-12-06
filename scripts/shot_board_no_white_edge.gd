## Screenshot classic board on dark BG after white-edge fix (2026-11-09).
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
	for _i in 10:
		await process_frame
	ui._start_new(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVAI)
	await process_frame
	if ui._board != null:
		ui._board.set_board_color(MangqiBoard2DView.BOARD_LIGHT_WOOD)
	ui._status.text = "棋盤外白邊裁淨｜深底｜board-4x8 alpha"
	for _j in 16:
		await process_frame
	var path := abs_out.path_join("board_no_white_edge_classic_20261109.png")
	get_root().get_viewport().get_texture().get_image().save_png(path)
	print("SHOT_BOARD_NO_WHITE_EDGE ", path)
	print("SHOT_BOARD_NO_WHITE_EDGE_OK")
	quit(0)
