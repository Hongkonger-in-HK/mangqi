## 學校流程經典高／中／低（超 Sai／難5／Gemini）對局 HUD＋選角開局＋其他模式抽樣。
## 新目錄；不要覆寫更早截圖組。選單 1280×720，對局／HUD 1280×800。
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots/home_flow_gemini_school_low_20261114")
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

	# 01 選角頁：單人選金金，右上確定可用（1280×720）
	ui.debug_set_player(0)
	ui.debug_clear_chars()
	ui._on_mode(0)
	ui._on_diff(2)
	ui.debug_open_char()
	ui.debug_select_char(0)
	for _a in 12:
		await process_frame
	_save(abs_out, "01_char_confirm_ready.png")
	print("CHAR_CONFIRM disabled=", ui.debug_confirm_disabled(), " ready=", ui.debug_confirm_ready(), " ", _win_size())

	# 02 點確定進對局（學校經典低＝Gemini），HUD 1280×800
	ui.debug_press_confirm()
	for _b in 28:
		await process_frame
	_save(abs_out, "02_char_confirm_enter_classic_low.png")
	_log_classic(ui, "CHAR_ENTER_LOW")

	# 03 經典單人高＝超 Sai
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 0, 0, 0, [0])
	ui.debug_start_match()
	for _c in 28:
		await process_frame
	_save(abs_out, "03_classic_solo_high.png")
	_log_classic(ui, "CLASSIC_SOLO_HIGH")

	# 04 經典單人中＝難5
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 0, 0, 1, [0])
	ui.debug_start_match()
	for _d in 28:
		await process_frame
	_save(abs_out, "04_classic_solo_mid.png")
	_log_classic(ui, "CLASSIC_SOLO_MID")

	# 05 經典單人低＝Gemini
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 0, 0, 2, [0])
	ui.debug_start_match()
	for _e in 28:
		await process_frame
	_save(abs_out, "05_classic_solo_low.png")
	_log_classic(ui, "CLASSIC_SOLO_LOW")

	# 06 四人單人「低」（應仍為 Grok／MID，不是 Gemini）
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 0, 1, 2, [0])
	ui.debug_start_match()
	for _f in 28:
		await process_frame
	_save(abs_out, "06_four_solo_low.png")
	print("FOUR_SOLO_LOW ", _win_size(), " ", _status_probe(ui), " four_level=", _four_level(ui))

	# 07 立體盲棋（體 U+9AD4；既有 API 不帶難度）
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 0, 2, 1, [0])
	ui.debug_start_match()
	for _g in 40:
		await process_frame
	_save(abs_out, "07_stereo_solo.png")
	print("STEREO_SOLO ", _win_size(), " ", _status_probe(ui))

	# 08 冚棋單人「低」（冚 U+519A；應仍為 Grok／MID）
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 0, 3, 2, [0])
	ui.debug_start_match()
	for _h in 28:
		await process_frame
	_save(abs_out, "08_kam_solo_low.png")
	print("KAM_SOLO_LOW ", _win_size(), " ", _status_probe(ui), " kam_level=", _kam_level(ui))

	print("SHOT_HOME_FLOW_GEMINI_SCHOOL_LOW_20261114_OK ", abs_out)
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
				var ai = session.get("_ai")
				level_txt += " class=" + (ai.get_class() if ai != null else "null")
				if ai is MangqiGeminiAi:
					level_txt += " GeminiAi"
				elif ai is MangqiMidAi:
					level_txt += " MidAi"
				elif ai is MangqiSaiAi:
					level_txt += " SaiAi"
				elif ai is MangqiScaledAi:
					level_txt += " ScaledAi"
			var st = match_ui.get("_status")
			if st != null:
				status_txt = str(st.text)
			var nr = match_ui.get("_name_right")
			if nr != null:
				name_r = str(nr.text)
	print("%s %s level=%s right=%s status=%s" % [tag, _win_size(), level_txt, name_r, status_txt])


func _four_level(ui: Control) -> String:
	var home = ui.get("_battle_home")
	if home == null:
		return "?"
	var fui = home.get("_four_match_ui")
	if fui == null:
		return "no-four-ui"
	var session = fui.get("session")
	if session == null:
		return "no-session"
	if session.has_method("ai_level_label"):
		return str(session.ai_level_label()) + " raw=" + str(session.get("ai_level"))
	return str(session.get("ai_level"))


func _kam_level(ui: Control) -> String:
	var home = ui.get("_battle_home")
	if home == null:
		return "?"
	var kui = home.get("_kam_match_ui")
	if kui == null:
		return "no-kam-ui"
	var session = kui.get("session")
	if session == null:
		return "no-session"
	if session.has_method("ai_level_label"):
		return str(session.ai_level_label()) + " raw=" + str(session.get("ai_level"))
	return str(session.get("ai_level"))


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
