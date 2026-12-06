## 選角頁：Jacky 海景底圖 + 程式疊四張角色卡與右下確定／返回。
## 新目錄，不要覆寫更早組。視窗 1280×720。不上測試站。
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots/home_flow_char_cards_code_20261114")
	DirAccess.make_dir_recursive_absolute(abs_out)
	var flow_vp := Vector2i(1280, 720)
	_resize_window(flow_vp)
	var ui_script: Script = load("res://scripts/ui/home_flow.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size = Vector2(flow_vp)
	root.add_child(ui)
	for _i in 16:
		await process_frame
	ui.size = Vector2(flow_vp)

	# 01 單人、未選角，「確定」停用／變暗；右下兩鍵與左下「學校」須清楚。
	ui.debug_set_player(0)
	ui.debug_clear_chars()
	ui.debug_open_char()
	for _a in 12:
		await process_frame
	_save(abs_out, "01_char_none_confirm_off.png")
	print("CONFIRM_NONE disabled=", ui.debug_confirm_disabled(), " ready=", ui.debug_confirm_ready())
	_dump_char_copy(ui)

	# 02 單人選金金，「確定」可按；金色描邊；右下兩鍵清楚。
	ui.debug_select_char(0)
	for _b in 10:
		await process_frame
	_save(abs_out, "02_char_solo_jinjin_confirm_on.png")
	print("CONFIRM_SOLO disabled=", ui.debug_confirm_disabled(), " ready=", ui.debug_confirm_ready())
	print("SHOT_HOME_FLOW_CHAR_CARDS_CODE_OK ", abs_out, " ", _win_size())
	quit(0)

func _dump_char_copy(ui: Control) -> void:
	var names: Array = ui._char_names
	var skills: Array = ui._char_skills
	var intros: Array = ui._char_intros
	for i in 4:
		print("COPY ", i, " ", names[i].text, " | ", skills[i].text, " | ", intros[i].text)

func _win_size() -> String:
	var win := root as Window
	if win:
		return "%dx%d scale=%s" % [win.size.x, win.size.y, str(win.content_scale_size)]
	return "no-win"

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
	print("SHOT ", fname, " ", img.get_width(), "x", img.get_height(), " mode=", img.get_format())
