## 學校選單換正稿（中上盲棋樂、右側確定／返回）熱區與截圖。
## 新目錄 Docs/screenshots/home_flow_menu_title_20261114/，不要覆寫既有 home_flow 或托盤截圖。
## 視窗 1280×720 COVER。不上測試站。
extends SceneTree

const OUT_DIR := "res://Docs/screenshots/home_flow_menu_title_20261114"
const FLOW_VP := Vector2i(1280, 720)

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var abs_out := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_out)
	print("GL ", RenderingServer.get_video_adapter_name(), " / ", RenderingServer.get_video_adapter_vendor())

	_resize_window(FLOW_VP)
	var ui_script: Script = load("res://scripts/ui/home_flow.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size = Vector2(FLOW_VP)
	root.add_child(ui)
	for _i in 16:
		await process_frame
	ui.size = Vector2(FLOW_VP)

	print("MENU_TEX=", ui.MENU_TEX_PATH)
	print("CHAR_TEX=", ui.CHAR_TEX_PATH)
	print("MAP_TEX=", ui.MAP_TEX_PATH)
	print("MENU_CONFIRM_SRC=", ui.MENU_CONFIRM_SRC)
	print("MENU_BACK_SRC=", ui.MENU_BACK_SRC)

	# Default: solo / classic / mid, then open school.
	ui.debug_set_player(0)
	ui._on_mode(0)
	ui._on_diff(1)
	ui.debug_open_school()
	for _a in 12:
		await process_frame
	_dump_menu(ui, "MENU_OPEN")

	# 00 work overlay of runtime-placed hotspots
	var overlay: Control = _make_overlay(ui)
	ui.add_child(overlay)
	for _b in 8:
		await process_frame
	_save(abs_out, "00_menu_hotspots_overlay.png")
	overlay.queue_free()
	overlay = null
	for _c in 4:
		await process_frame

	# 01 solo: 高中低 colorful, title, right confirm/back, no top-left back sprite
	ui.debug_set_player(0)
	ui._on_mode(0)
	ui._on_diff(1)
	ui.debug_open_school()
	for _d in 10:
		await process_frame
	_save(abs_out, "01_menu_solo.png")
	_dump_menu(ui, "MENU_SOLO")

	# 02 duo: difficulty dimmed
	ui.debug_set_player(1)
	ui.debug_open_school()
	for _e in 10:
		await process_frame
	_save(abs_out, "02_menu_duo_diff_disabled.png")
	_dump_menu(ui, "MENU_DUO")

	# 03 click the painted 確定 via the invisible confirm hotspot
	ui.debug_set_player(0)
	ui._on_mode(0)
	ui._on_diff(1)
	ui.debug_open_school()
	for _f in 8:
		await process_frame
	var confirm_rect: Rect2 = ui._confirm_btn.get_global_rect()
	print("CLICK_CONFIRM rect=", confirm_rect, " center=", confirm_rect.get_center(), " visible=", ui._confirm_btn.visible, " disabled=", ui._confirm_btn.disabled)
	await _click_at(confirm_rect.get_center())
	for _g in 10:
		await process_frame
	_save(abs_out, "03_char_after_confirm.png")
	_dump_screen(ui, "AFTER_CONFIRM")

	# 04 reopen school and click painted 返回 via the invisible back hotspot
	ui.debug_open_school()
	for _h in 8:
		await process_frame
	var back_rect: Rect2 = ui._hot_back.get_global_rect()
	print("CLICK_BACK rect=", back_rect, " center=", back_rect.get_center(), " visible=", ui._hot_back.visible, " disabled=", ui._hot_back.disabled)
	# Guard: confirm and back must not overlap at runtime.
	print("CONFIRM_BACK_OVERLAP=", confirm_rect.intersects(back_rect), " gap_y=", back_rect.position.y - (confirm_rect.position.y + confirm_rect.size.y))
	await _click_at(back_rect.get_center())
	for _i2 in 10:
		await process_frame
	_save(abs_out, "04_map_after_back.png")
	_dump_screen(ui, "AFTER_BACK")

	print("SHOT_HOME_FLOW_MENU_TITLE_20261114_OK ", abs_out, " ", _win_size())
	quit(0)


func _make_overlay(ui: Control) -> Control:
	var layer := Control.new()
	layer.name = "HotspotOverlay"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var items: Array = [
		["SOLO", ui._player_hots[0], Color(0.10, 0.85, 0.25, 0.28)],
		["DUO", ui._player_hots[1], Color(0.35, 0.75, 0.05, 0.28)],
		["CLASSIC", ui._mode_hots[0], Color(0.05, 0.45, 0.95, 0.28)],
		["FOUR", ui._mode_hots[1], Color(0.05, 0.30, 0.90, 0.28)],
		["STEREO", ui._mode_hots[2], Color(0.65, 0.25, 0.90, 0.28)],
		["KAM", ui._mode_hots[3], Color(0.85, 0.20, 0.70, 0.28)],
		["HIGH", ui._diff_hots[0], Color(0.90, 0.70, 0.05, 0.28)],
		["MID", ui._diff_hots[1], Color(0.95, 0.55, 0.05, 0.28)],
		["LOW", ui._diff_hots[2], Color(0.95, 0.40, 0.05, 0.28)],
		["CONFIRM", ui._confirm_btn, Color(0.05, 0.95, 0.20, 0.32)],
		["BACK", ui._hot_back, Color(0.95, 0.08, 0.08, 0.32)],
	]
	for item in items:
		var name: String = item[0]
		var ctrl: Control = item[1]
		var col: Color = item[2]
		var r: Rect2 = ctrl.get_global_rect()
		var box := ColorRect.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.color = col
		box.position = r.position
		box.size = r.size
		layer.add_child(box)
		var border := ReferenceRect.new()
		border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		border.editor_only = false
		border.border_color = Color(col.r, col.g, col.b, 1)
		border.border_width = 2
		border.position = r.position
		border.size = r.size
		layer.add_child(border)
		print("HOTSPOT ", name, " screen=", r, " src_est=", _src_from_screen(ui, r))
	return layer


func _src_from_screen(ui: Control, r: Rect2) -> Rect2:
	var pos: Vector2 = (r.position - ui._art_pos) / ui._art_scale
	var sz: Vector2 = r.size / ui._art_scale
	return Rect2(pos, sz)


func _dump_menu(ui: Control, tag: String) -> void:
	var dim := ""
	var sel := ""
	for p in ui._diff_dim:
		dim += "1" if p.visible else "0"
	for p in ui._diff_sel:
		sel += "1" if p.visible else "0"
	var tex_path := ""
	if ui._art_tex and ui._art_tex.texture:
		tex_path = str(ui._art_tex.texture.resource_path)
	print(tag, " screen=", ui._screen, " tex=", tex_path,
		" confirm_sprite=", ui._confirm_sprite.visible,
		" back_sprite=", ui._back_sprite.visible,
		" confirm_btn=", ui._confirm_btn.visible, "/", ui._confirm_btn.disabled,
		" hot_back=", ui._hot_back.visible, "/", ui._hot_back.disabled,
		" dim=", dim, " sel=", sel, " ", _win_size())


func _dump_screen(ui: Control, tag: String) -> void:
	var tex_path := ""
	if ui._art_tex and ui._art_tex.texture:
		tex_path = str(ui._art_tex.texture.resource_path)
	print(tag, " screen=", ui._screen, " tex=", tex_path,
		" confirm_sprite=", ui._confirm_sprite.visible,
		" back_sprite=", ui._back_sprite.visible, " ", _win_size())


func _click_at(pos: Vector2) -> void:
	var vp := get_root()
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	vp.push_input(motion, true)
	await process_frame
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = pos
	press.global_position = pos
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	vp.push_input(press, true)
	await process_frame
	await process_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = pos
	release.global_position = pos
	release.button_mask = 0
	vp.push_input(release, true)
	for _i in 4:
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
	print("SHOT ", fname, " ", img.get_width(), "x", img.get_height(), " format=", img.get_format())
