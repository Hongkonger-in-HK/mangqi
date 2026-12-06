## 選角右上「確定」截圖（新目錄；不要覆寫更早組）。
## 選角頁 1280×720，確定疊在右上；對局 HUD 1280×800。
## 學校選單確定仍在右下船位。底圖沿用官方 char-v2，不出 v3。
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots/home_flow_char_confirm_topright_20261114")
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

	# 01 單人、未選角，「確定」停用
	ui.debug_set_player(0)
	ui.debug_clear_chars()
	ui.debug_open_char()
	for _a in 10:
		await process_frame
	_save(abs_out, "01_char_none_confirm_off.png")
	print("CONFIRM_NONE disabled=", ui.debug_confirm_disabled(), " ready=", ui.debug_confirm_ready())

	# 02 單人選 1，「確定」可用
	ui.debug_select_char(0)
	for _b in 8:
		await process_frame
	_save(abs_out, "02_char_solo_one_confirm_on.png")
	print("CONFIRM_SOLO disabled=", ui.debug_confirm_disabled(), " ready=", ui.debug_confirm_ready())

	# 03 雙人只選 1，「確定」停用
	ui.debug_close_char()
	ui.debug_set_player(1)
	ui.debug_clear_chars()
	ui.debug_open_char()
	ui.debug_select_char(0)
	for _c in 8:
		await process_frame
	_save(abs_out, "03_char_duo_one_confirm_off.png")
	print("CONFIRM_DUO1 disabled=", ui.debug_confirm_disabled(), " ready=", ui.debug_confirm_ready())

	# 04 雙人選 2，「確定」可用
	ui.debug_select_char(1)
	for _d in 8:
		await process_frame
	_save(abs_out, "04_char_duo_two_confirm_on.png")
	print("CONFIRM_DUO2 disabled=", ui.debug_confirm_disabled(), " ready=", ui.debug_confirm_ready())

	# 05 返回學校選單，雙人選擇仍在
	ui.debug_close_char()
	for _e in 8:
		await process_frame
	_save(abs_out, "05_school_after_back.png")

	# 06 經典單人開局 HUD 1280×800
	ui.debug_set_player(0)
	ui.debug_clear_chars()
	ui.debug_open_char()
	ui.debug_select_char(0)
	for _f in 6:
		await process_frame
	ui.debug_start_match()
	for _g in 24:
		await process_frame
	_save(abs_out, "06_classic_solo_hud.png")
	print("HUD_CLASSIC_SOLO ", _win_size())

	# 07 經典雙人開局
	ui.debug_return_from_match()
	_resize_window(flow_vp)
	ui.size = Vector2(flow_vp)
	for _h in 8:
		await process_frame
	ui.debug_set_player(1)
	ui.debug_clear_chars()
	ui.debug_open_char()
	ui.debug_select_char(0)
	ui.debug_select_char(1)
	for _i2 in 6:
		await process_frame
	ui.debug_start_match()
	for _j in 24:
		await process_frame
	_save(abs_out, "07_classic_duo_hud.png")
	print("HUD_CLASSIC_DUO ", _win_size())

	# 08 四人盲棋單人（現有預設分座）
	ui.debug_return_from_match()
	_resize_window(flow_vp)
	ui.size = Vector2(flow_vp)
	for _k in 8:
		await process_frame
	ui.debug_set_player(0)
	ui._on_mode(1)
	ui.debug_clear_chars()
	ui.debug_open_char()
	ui.debug_select_char(0)
	for _m in 6:
		await process_frame
	ui.debug_start_match()
	for _n in 24:
		await process_frame
	_save(abs_out, "08_four_solo_hud.png")
	print("HUD_FOUR_SOLO ", _win_size())

	# 09 立體盲棋單人（現有 API 無難度參數）
	ui.debug_return_from_match()
	_resize_window(flow_vp)
	ui.size = Vector2(flow_vp)
	for _o in 8:
		await process_frame
	ui.debug_set_player(0)
	ui._on_mode(2)
	ui.debug_clear_chars()
	ui.debug_open_char()
	ui.debug_select_char(0)
	for _p in 6:
		await process_frame
	ui.debug_start_match()
	for _q in 36:
		await process_frame
	_save(abs_out, "09_stereo_solo_hud.png")
	print("HUD_STEREO_SOLO ", _win_size())

	# 10 冚棋單人（不帶角色技能）
	ui.debug_return_from_match()
	_resize_window(flow_vp)
	ui.size = Vector2(flow_vp)
	for _r in 8:
		await process_frame
	ui.debug_set_player(0)
	ui._on_mode(3)
	ui.debug_clear_chars()
	ui.debug_open_char()
	ui.debug_select_char(0)
	for _s in 6:
		await process_frame
	ui.debug_start_match()
	for _t in 24:
		await process_frame
	_save(abs_out, "10_kam_solo_hud.png")
	print("HUD_KAM_SOLO ", _win_size())

	print("SHOT_HOME_FLOW_CHAR_CONFIRM_TOPRIGHT_OK ", abs_out)
	quit(0)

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
