## 首頁整頁可點、地圖「開發中」、圖三／圖四選單選角、經典單人座位身分截圖。
## 新目錄，不要覆寫 classic_hud_tray_v7_20261114 或既有 home_flow 目錄。
## 選單／選角 1280×720；經典對局由學校流程開局，HUD 1280×800。
extends SceneTree

const OUT_DIR := "res://Docs/screenshots/home_flow_click_seats_20261114"
const MARGIN_TOL := 1.0
const AI_SKILL := "？？？"  # U+FF1F × 3
const TOAST_DEV := "開發中"  # U+958B U+767C U+4E2D

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var abs_out := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_out)
	_print_font_and_copy()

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

	# 01 首頁（整頁可點，熱區應等於視窗）
	ui.debug_show_home()
	for _a in 8:
		await process_frame
	_save(abs_out, "01_home.png")
	var home_r: Rect2 = ui.debug_hot_click_rect()
	print("HOME_CLICK rect=", home_r, " covers=", home_r.position == Vector2.ZERO and home_r.size == Vector2(flow_vp), " ", _win_size())

	# 02 地圖
	ui.debug_show_map()
	for _b in 8:
		await process_frame
	_save(abs_out, "02_map.png")
	var map_r: Rect2 = ui.debug_hot_click_rect()
	print("MAP_NO_FULLPAGE click_visible=", ui._hot_click.visible, " click_rect=", map_r)

	# 03-05 學界賽／全港賽／國際賽 →「開發中」
	var toast_names: PackedStringArray = ["03_map_toast_xuejie.png", "04_map_toast_quangang.png", "05_map_toast_guoji.png"]
	var toast_tags: PackedStringArray = ["學界賽", "全港賽", "國際賽"]
	for i in 3:
		ui.debug_show_map()
		for _c in 4:
			await process_frame
		ui.debug_press_tournament(i)
		for _d in 4:
			await process_frame
		_save(abs_out, toast_names[i])
		_print_toast(ui, toast_tags[i])

	# 06 新選單：單人（難度可用）
	ui.debug_set_player(0)
	ui._on_mode(0)
	ui._on_diff(1)
	ui.debug_open_school()
	for _e in 10:
		await process_frame
	_save(abs_out, "06_menu_solo.png")
	print("MENU_SOLO dim=", _diff_dim_flags(ui), " sel=", _diff_sel_flags(ui), " ", _win_size())

	# 07 新選單：雙人（難度蓋住／停用，無新文案）
	ui.debug_set_player(1)
	ui.debug_open_school()
	for _f in 10:
		await process_frame
	_save(abs_out, "07_menu_duo_diff_disabled.png")
	print("MENU_DUO dim=", _diff_dim_flags(ui), " sel=", _diff_sel_flags(ui), " ", _win_size())

	# 08 選角：單人未選，確定停用＋遮罩
	ui.debug_set_player(0)
	ui.debug_clear_chars()
	ui.debug_open_char()
	for _g in 10:
		await process_frame
	_save(abs_out, "08_char_none_confirm_off.png")
	print("CHAR_NONE disabled=", ui.debug_confirm_disabled(), " ready=", ui.debug_confirm_ready(), " dim=", ui.debug_confirm_dim_visible(), " cards_built=", ui._char_cards.size())

	# 09 選角：單人選金金，確定可用、無遮罩
	ui.debug_select_char(0)
	for _h in 8:
		await process_frame
	_save(abs_out, "09_char_solo_selected_confirm_on.png")
	print("CHAR_SOLO disabled=", ui.debug_confirm_disabled(), " ready=", ui.debug_confirm_ready(), " dim=", ui.debug_confirm_dim_visible())

	# 10 選角：雙人選金金＋阿雞，確定可用
	ui.debug_set_player(1)
	ui.debug_clear_chars()
	ui.debug_open_char()
	ui.debug_select_char(0)
	ui.debug_select_char(1)
	for _i2 in 8:
		await process_frame
	_save(abs_out, "10_char_duo_two_selected_confirm_on.png")
	print("CHAR_DUO disabled=", ui.debug_confirm_disabled(), " ready=", ui.debug_confirm_ready(), " dim=", ui.debug_confirm_dim_visible(), " picked=", ui._picked)

	# 11 經典單人高＝超 Sai，開局空槽
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 0, 0, 0, [0])
	ui.debug_start_match()
	for _j in 30:
		await process_frame
	_save(abs_out, "11_classic_solo_high_empty.png")
	var ok_high := _log_classic(ui, "CLASSIC_SOLO_HIGH", true, "超 Sai", "棋力")
	var m_high := _measure_trays(ui, "SOLO_HIGH_EMPTY")

	# 12 經典單人低＝Gemini，開局空槽（左阿雞）
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 0, 0, 2, [1])
	ui.debug_start_match()
	for _k in 30:
		await process_frame
	_save(abs_out, "12_classic_solo_low_empty.png")
	var ok_low := _log_classic(ui, "CLASSIC_SOLO_LOW", true, "Gemini", "窺車")
	var m_low := _measure_trays(ui, "SOLO_LOW_EMPTY")

	# 13 經典雙人：金金／阿雞，兩邊真實技能
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 1, 0, 1, [0, 1])
	ui.debug_start_match()
	for _l in 30:
		await process_frame
	_save(abs_out, "13_classic_duo_empty.png")
	var ok_duo := _log_classic(ui, "CLASSIC_DUO", false, "阿雞", "棋力")
	var m_duo := _measure_trays(ui, "DUO_EMPTY")

	# 14 單人高＋有子托盤（同一學校流程對局內填子，不另開 gemini4 示範配對）
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 0, 0, 0, [0])
	ui.debug_start_match()
	for _m in 30:
		await process_frame
	var cui := _classic_ui(ui)
	if cui != null:
		_fill_trays(cui)
		_freeze_clock(cui, 83)
	for _n in 8:
		await process_frame
	_save(abs_out, "14_classic_solo_high_captured.png")
	var ok_high_cap := _log_classic(ui, "CLASSIC_SOLO_HIGH_CAP", true, "超 Sai", "棋力")
	var m_high_cap := _measure_trays(ui, "SOLO_HIGH_CAP")

	# 15 雙人有子托盤
	await _back_to_flow(ui, flow_vp)
	await _prep_school(ui, flow_vp, 1, 0, 1, [0, 1])
	ui.debug_start_match()
	for _o in 30:
		await process_frame
	cui = _classic_ui(ui)
	if cui != null:
		_fill_trays(cui)
		_freeze_clock(cui, 83)
	for _p in 8:
		await process_frame
	_save(abs_out, "15_classic_duo_captured.png")
	var ok_duo_cap := _log_classic(ui, "CLASSIC_DUO_CAP", false, "阿雞", "棋力")
	var m_duo_cap := _measure_trays(ui, "DUO_CAP")

	var all_ok := ok_high and ok_low and ok_duo and ok_high_cap and ok_duo_cap and m_high and m_low and m_duo and m_high_cap and m_duo_cap
	if all_ok:
		print("SHOT_HOME_FLOW_CLICK_SEATS_20261114_OK ", abs_out)
		quit(0)
	else:
		print("SHOT_HOME_FLOW_CLICK_SEATS_20261114_FAIL ", abs_out)
		quit(1)


func _print_font_and_copy() -> void:
	print("TOAST ", TOAST_DEV, " cps=", _cps(TOAST_DEV), " expect=958B,767C,4E2D")
	print("AI_SKILL ", AI_SKILL, " cps=", _cps(AI_SKILL), " expect=FF1F,FF1F,FF1F const=", MangqiClassicHudChrome.AI_SKILL_HIDDEN_LABEL)
	var font: Font = load("res://assets/fonts/mangqi-ui-yuan-heavy-subset.ttf")
	if font == null:
		print("FONT load failed")
		return
	for cp in [0x767C, 0x958B, 0x4E2D, 0x519A, 0x9AD4, 0xFF1F, 0x53D1]:
		var idx: int = font.get_glyph_index(32, cp, 0)
		print("FONT glyph U+%04X idx=%d present=%s" % [cp, idx, str(idx != 0)])


func _cps(s: String) -> String:
	var parts: PackedStringArray = []
	for i in s.length():
		parts.append("%04X" % s.unicode_at(i))
	return ",".join(parts)


func _print_toast(ui: Control, tag: String) -> void:
	var hint: Label = ui._hint
	var txt := hint.text if hint else ""
	print("TOAST_%s visible=%s text=%s cps=%s expect=%s" % [tag, str(hint.visible if hint else false), txt, _cps(txt), _cps(TOAST_DEV)])


func _diff_dim_flags(ui: Control) -> String:
	var bits: PackedStringArray = []
	for p in ui._diff_dim:
		bits.append("1" if p.visible else "0")
	return "".join(bits)


func _diff_sel_flags(ui: Control) -> String:
	var bits: PackedStringArray = []
	for p in ui._diff_sel:
		bits.append("1" if p.visible else "0")
	return "".join(bits)


func _classic_ui(flow: Control) -> Control:
	var home = flow.get("_battle_home")
	if home == null or not is_instance_valid(home):
		return null
	var match_ui = home.get("_match_ui")
	if match_ui == null or not is_instance_valid(match_ui):
		return null
	return match_ui


func _log_classic(flow: Control, tag: String, expect_solo: bool, expect_right: String, expect_left_skill: String) -> bool:
	var cui := _classic_ui(flow)
	if cui == null:
		print("%s MISSING_CLASSIC_UI %s" % [tag, _win_size()])
		return false
	var session = cui.get("session")
	if session == null:
		print("%s NO_SESSION" % tag)
		return false
	var id_a: int = int(session.selected_character_id)
	var id_b: int = int(session.selected_character_b_id)
	var mode = session.mode
	var name_l := str(cui._name_left.text) if cui._name_left else ""
	var name_r := str(cui._name_right.text) if cui._name_right else ""
	var sk_l := str(cui._skill_btn_left.text) if cui._skill_btn_left else ""
	var sk_r := str(cui._skill_btn_right.text) if cui._skill_btn_right else ""
	var sk_r_vis: bool = cui._skill_btn_right != null and cui._skill_btn_right.visible
	var sk_r_dis: bool = cui._skill_btn_right != null and cui._skill_btn_right.disabled
	var right_tex = cui._avatar_right.texture if cui._avatar_right else null
	var level := ""
	if session.has_method("ai_level_label"):
		level = str(session.ai_level_label())
	print(
		"%s %s mode=%s id_a=%d id_b=%d level=%s names=%s/%s skills=%s/%s right_vis=%s right_dis=%s right_tex=%s skill_cps=%s"
		% [tag, _win_size(), str(mode), id_a, id_b, level, name_l, name_r, sk_l, sk_r, str(sk_r_vis), str(sk_r_dis), str(right_tex != null), _cps(sk_r)]
	)
	var ok := true
	if expect_solo:
		if id_b != -1:
			print("%s FAIL char_b_id=%d want -1" % [tag, id_b])
			ok = false
		if int(mode) != int(MangqiMatchSession.Mode.PVAI):
			print("%s FAIL mode not PVAI" % tag)
			ok = false
		if name_r != expect_right:
			print("%s FAIL right name %s want %s" % [tag, name_r, expect_right])
			ok = false
		if sk_r != AI_SKILL or _cps(sk_r) != "FF1F,FF1F,FF1F":
			print("%s FAIL right skill %s cps=%s" % [tag, sk_r, _cps(sk_r)])
			ok = false
		if not sk_r_vis or not sk_r_dis:
			print("%s FAIL right skill should be visible+disabled" % tag)
			ok = false
		if right_tex == null:
			print("%s FAIL right AI bust missing (expect grok.png)" % tag)
			ok = false
		print("%s AI_BUST_PATH=%s" % [tag, MangqiClassicHudChrome.AI_BUST_PATH])
	else:
		if id_b < 0:
			print("%s FAIL duo char_b_id=%d" % [tag, id_b])
			ok = false
		if int(mode) != int(MangqiMatchSession.Mode.PVP):
			print("%s FAIL mode not PVP" % tag)
			ok = false
		if name_l == "" or name_r == "" or name_r == "超 Sai" or name_r == "Gemini" or name_r == "難5":
			print("%s FAIL duo names look like AI %s/%s" % [tag, name_l, name_r])
			ok = false
		if sk_l == AI_SKILL or sk_r == AI_SKILL or sk_r.find("？") >= 0:
			print("%s FAIL duo should not show ？？？ %s/%s" % [tag, sk_l, sk_r])
			ok = false
	if sk_l != expect_left_skill:
		print("%s FAIL left skill %s want %s" % [tag, sk_l, expect_left_skill])
		ok = false
	return ok


func _measure_trays(flow: Control, tag: String) -> bool:
	var cui := _classic_ui(flow)
	if cui == null or cui._tray_left == null or cui._tray_right == null:
		print("MEASURE %s missing trays" % tag)
		return false
	var ok := _print_margins(tag, "L", cui._tray_left) and _print_margins(tag, "R", cui._tray_right)
	ok = _print_clearance(tag, cui) and ok
	return ok


func _print_margins(tag: String, side: String, tray: Control) -> bool:
	var m: Dictionary = tray.grid_margins_in_card()
	var left := float(m["left"])
	var right := float(m["right"])
	var top := float(m["top"])
	var bottom := float(m["bottom"])
	var ok := absf(left - right) <= MARGIN_TOL and absf(top - bottom) <= MARGIN_TOL and left >= 0.0 and right >= 0.0 and top >= 0.0 and bottom >= 0.0
	print(
		"MEASURE %s tray=%s left=%.3f right=%.3f top=%.3f bottom=%.3f painted=%d data=%d ok=%s"
		% [tag, side, left, right, top, bottom, tray.painted_count(), tray.data_count(), "Y" if ok else "N"]
	)
	return ok


func _print_clearance(tag: String, ui: Control) -> bool:
	var tr_l: Rect2 = ui._tray_left.get_global_rect()
	var tr_r: Rect2 = ui._tray_right.get_global_rect()
	var board_r: Rect2 = ui._board.get_global_rect()
	var nm_l: Rect2 = ui._name_left.get_global_rect()
	var nm_r: Rect2 = ui._name_right.get_global_rect()
	var av_l: Rect2 = ui._avatar_left_frame.get_global_rect()
	var av_r: Rect2 = ui._avatar_right_frame.get_global_rect()
	var gap_l: float = board_r.position.x - (tr_l.position.x + tr_l.size.x)
	var gap_r: float = tr_r.position.x - (board_r.position.x + board_r.size.x)
	var overlap := (
		tr_l.grow(-2).intersects(board_r.grow(-2))
		or tr_r.grow(-2).intersects(board_r.grow(-2))
		or tr_l.grow(-2).intersects(av_l.grow(-2))
		or tr_r.grow(-2).intersects(av_r.grow(-2))
		or tr_l.grow(-2).intersects(nm_l.grow(-2))
		or tr_r.grow(-2).intersects(nm_r.grow(-2))
	)
	print("CLEARANCE %s gapL=%.3f gapR=%.3f overlap=%s" % [tag, gap_l, gap_r, "Y" if overlap else "N"])
	return not overlap and gap_l > 0.0 and gap_r > 0.0


func _fill_trays(ui: Control) -> void:
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.colors_assigned = true
	ui.session.rules.first_mover_color = MangqiPiece.ColorSide.RED
	ui.session.rules.side_to_move = MangqiPiece.ColorSide.RED
	var board: MangqiBoard = ui.session.rules.board
	var removed_black := 0
	var removed_red := 0
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null:
				continue
			if int(p.color) == int(MangqiPiece.ColorSide.BLACK) and removed_black < 11:
				board.set_piece(x, y, null)
				removed_black += 1
			elif int(p.color) == int(MangqiPiece.ColorSide.RED) and removed_red < 7:
				board.set_piece(x, y, null)
				removed_red += 1
	for y2 in MangqiBoard.HEIGHT:
		for x2 in MangqiBoard.WIDTH:
			var p2: MangqiPiece = board.get_piece(x2, y2)
			if p2 != null:
				p2.is_revealed = true
	ui._selected = Vector2i(-1, -1)
	ui._sync_classic_trays()
	ui._refresh_seat_chrome()
	ui._refresh()


func _freeze_clock(ui: Control, sec: int) -> void:
	ui._clock_running = false
	ui._clock_frozen_sec = sec
	if ui._clock_timer:
		ui._clock_timer.stop()
	ui._refresh_clock_label()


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
