## 學生頭像＋拿掉提示詞＋高中低對檔截圖（新目錄；不要覆寫更早組）。
## 對局 HUD 1280×800。沿用官方 char-v2 選角底，不覆寫 classic_hud_busts。
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots/home_flow_student_busts_20261114")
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

	# 01 經典單人高＝超 Sai，金金 vs Grok 頭像
	await _prep_school(ui, flow_vp, 0, 0, 0, [0])
	ui.debug_start_match()
	for _a in 24:
		await process_frame
	_save(abs_out, "01_classic_solo_high.png")
	_log_classic(ui, "CLASSIC_SOLO_HIGH")

	# 02 經典單人中＝難 5，同一張 Grok 頭像
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 0, 0, 1, [0])
	ui.debug_start_match()
	for _b in 24:
		await process_frame
	_save(abs_out, "02_classic_solo_mid.png")
	_log_classic(ui, "CLASSIC_SOLO_MID")

	# 03 經典單人低＝Gemini（2026-11-14 對檔；本檔舊截圖目錄不覆寫）
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 0, 0, 2, [0])
	ui.debug_start_match()
	for _c in 24:
		await process_frame
	_save(abs_out, "03_classic_solo_low.png")
	_log_classic(ui, "CLASSIC_SOLO_LOW")

	# 04 經典雙人，金金 vs 阿雞
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 1, 0, 1, [0, 1])
	ui.debug_start_match()
	for _d in 24:
		await process_frame
	_save(abs_out, "04_classic_duo.png")
	_log_classic(ui, "CLASSIC_DUO")

	# 05 四人單人（頭像＋無教學提示）
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 0, 1, 1, [0])
	ui.debug_start_match()
	for _e in 24:
		await process_frame
	_save(abs_out, "05_four_solo.png")
	print("FOUR_SOLO ", _win_size(), " ", _status_probe(ui))

	# 06 立體盲棋單人（既有 API 不帶難度）
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 0, 2, 1, [0])
	ui.debug_start_match()
	for _f in 36:
		await process_frame
	_save(abs_out, "06_stereo_solo.png")
	print("STEREO_SOLO ", _win_size(), " ", _status_probe(ui))

	# 07 冚棋單人（技能句；顯示頭像但不帶技能）
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 0, 3, 1, [0])
	ui.debug_start_match()
	for _g in 24:
		await process_frame
	_save(abs_out, "07_kam_solo.png")
	print("KAM_SOLO ", _win_size(), " ", _status_probe(ui))

	print("SHOT_HOME_FLOW_STUDENT_BUSTS_OK ", abs_out)
	quit(0)

func _prep_school(ui: Control, flow_vp: Vector2i, player: int, mode: int, diff: int, chars: Array) -> void:
	_resize_window(flow_vp)
	ui.size = Vector2(flow_vp)
	for _i in 8:
		await process_frame
	ui.debug_set_player(player)
	ui._on_mode(mode)
	ui._on_diff(diff)
	ui.debug_clear_chars()
	ui.debug_open_char()
	for id in chars:
		ui.debug_select_char(int(id))
	for _j in 6:
		await process_frame

func _back_to_flow(ui: Control, flow_vp: Vector2i) -> void:
	ui.debug_return_from_match()
	_resize_window(flow_vp)
	ui.size = Vector2(flow_vp)
	for _i in 8:
		await process_frame

func _log_classic(ui: Control, tag: String) -> void:
	var level_txt := "?"
	var status_txt := ""
	var name_r := ""
	var home = ui.get("_battle_home")
	if home != null and is_instance_valid(home):
		var match_ui = home.get("_match_ui")
		if match_ui != null and is_instance_valid(match_ui):
			var session = match_ui.get("session")
			if session != null and session.has_method("ai_level_label"):
				level_txt = str(session.ai_level_label()) + " raw=" + str(session.get("ai_level"))
			var st = match_ui.get("_status")
			if st != null:
				status_txt = str(st.text)
			var nr = match_ui.get("_name_right")
			if nr != null:
				name_r = str(nr.text)
	print("%s %s level=%s right=%s status=%s" % [tag, _win_size(), level_txt, name_r, status_txt])

func _status_probe(ui: Control) -> String:
	var home = ui.get("_battle_home")
	if home == null or not is_instance_valid(home):
		return "no-home"
	var parts: PackedStringArray = []
	for key in ["_match_ui", "_four_match_ui", "_stack_match_ui", "_kam_match_ui"]:
		var node = home.get(key)
		if node != null and is_instance_valid(node) and bool(node.visible):
			var st = node.get("_status")
			var hint = node.get("_hint")
			var turn = node.get("_turn")
			var nocast = node.get("_no_cast_label")
			parts.append(key)
			if st != null:
				parts.append("status=" + str(st.text))
			if hint != null:
				parts.append("hint=" + str(hint.text))
			if turn != null:
				parts.append("turn=" + str(turn.text))
			if nocast != null:
				parts.append("nocast=" + str(nocast.text))
	return " | ".join(parts)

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
	print("SHOT ", fname, " ", img.get_width(), "x", img.get_height())
