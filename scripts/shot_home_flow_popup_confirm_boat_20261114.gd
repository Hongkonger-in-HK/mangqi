## 1280×720 screenshots: original popup (title 盲棋樂) + confirm over the boat + char v2.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots/home_flow_popup_confirm_boat_20261114")
	DirAccess.make_dir_recursive_absolute(abs_out)
	var vp := Vector2i(1280, 720)
	_resize_window(vp)
	var ui_script: Script = load("res://scripts/ui/home_flow.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size = Vector2(vp)
	root.add_child(ui)
	for _i in 16:
		await process_frame
	ui.size = Vector2(vp)
	ui.debug_show_home()
	for _j in 8:
		await process_frame
	_save(abs_out, "01_home.png")
	ui.debug_show_map()
	for _k in 8:
		await process_frame
	_save(abs_out, "02_map.png")
	ui.debug_open_school()
	ui.debug_set_player(0)
	for _m in 8:
		await process_frame
	_save(abs_out, "03_school_menu_solo.png")
	ui.debug_set_player(1)
	for _n in 8:
		await process_frame
	_save(abs_out, "04_school_menu_duo.png")
	ui.debug_set_player(0)
	ui.debug_clear_chars()
	ui.debug_open_char()
	ui.debug_select_char(0)
	for _p in 8:
		await process_frame
	_save(abs_out, "05_char_solo.png")
	ui.debug_close_char()
	ui.debug_set_player(1)
	ui.debug_clear_chars()
	ui.debug_open_char()
	ui.debug_select_char(0)
	ui.debug_select_char(1)
	for _q in 8:
		await process_frame
	_save(abs_out, "06_char_duo.png")
	ui.debug_close_char()
	for _r in 8:
		await process_frame
	_save(abs_out, "07_school_after_back.png")
	print("SHOT_HOME_FLOW_POPUP_CONFIRM_BOAT_OK ", abs_out)
	quit(0)

func _resize_window(vp: Vector2i) -> void:
	var win := root as Window
	if win:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		win.content_scale_size = Vector2i(0, 0)
		win.size = vp
	root.size = vp
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(vp)
	DisplayServer.window_set_position(Vector2i(0, 0))

func _save(abs_out: String, fname: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	var path := abs_out.path_join(fname)
	img.save_png(path)
	print("SHOT ", fname, " ", img.get_width(), "x", img.get_height())
