## School menu try6 swap shots (2026-11-21). New dir, do not overwrite official art or older shot folders.
## Native xvfb window at 1280x720 and 1600x900 COVER. Not web letterbox, not --headless, not --quit-after, not DISPLAY=:4.
extends SceneTree

const OUT_DIR := "res://Docs/screenshots/school_menu_try6_20261121"
const VP_1280 := Vector2i(1280, 720)
const VP_1600 := Vector2i(1600, 900)

var _failed := false

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var abs_out := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_out)
	print("GL ", RenderingServer.get_video_adapter_name(), " / ", RenderingServer.get_video_adapter_vendor())

	var ui_script: Script = load("res://scripts/ui/home_flow.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(ui)
	await _wait(16)

	print("MENU_TEX_PATH=", ui.MENU_TEX_PATH)
	var tex_path := ""
	if ui._menu_tex:
		tex_path = str(ui._menu_tex.resource_path)
		print("MENU_TEX_LOADED size=", ui._menu_tex.get_width(), "x", ui._menu_tex.get_height(), " path=", tex_path)
	else:
		push_error("FAIL menu texture did not load")
		_failed = true
	if ui.MENU_TEX_PATH != "res://assets/ui/home_map/Jacky-school-menu-title-rim-try6-20261121.png":
		push_error("FAIL MENU_TEX_PATH is not try6")
		_failed = true
	if not tex_path.ends_with("Jacky-school-menu-title-rim-try6-20261121.png"):
		push_error("FAIL loaded menu tex path is not try6: %s" % tex_path)
		_failed = true

	for vp in [VP_1280, VP_1600]:
		await _apply_vp(ui, vp)
		var tag := "%dx%d" % [vp.x, vp.y]
		print("VP_READY ", tag, " ", _win_size(), " art_scale=", ui._art_scale, " art_pos=", ui._art_pos, " src=", ui._src_size())

		# 01 default: solo + classic + mid
		ui.debug_set_player(0)
		ui._on_mode(0)
		ui._on_diff(1)
		ui.debug_open_school()
		await _wait(12)
		_dump_menu(ui, "DEFAULT_" + tag)
		_assert_default(ui, tag)
		_save(abs_out, "01_default_solo_classic_mid_%s.png" % tag)

		# hotspot overlay on the default state
		var overlay: Control = _make_overlay(ui)
		ui.add_child(overlay)
		await _wait(8)
		_save(abs_out, "00_hotspots_overlay_%s.png" % tag)
		overlay.queue_free()
		overlay = null
		await _wait(4)

		# click DUO hotspot from default
		var duo_rect: Rect2 = ui._player_hots[1].get_global_rect()
		print("CLICK_DUO rect=", duo_rect, " center=", duo_rect.get_center())
		await _click_at(duo_rect.get_center())
		await _wait(10)
		_dump_menu(ui, "AFTER_CLICK_DUO_" + tag)
		_assert_duo(ui, tag)
		_save(abs_out, "02_duo_%s.png" % tag)

		# click SOLO then STEREO
		var solo_rect: Rect2 = ui._player_hots[0].get_global_rect()
		print("CLICK_SOLO rect=", solo_rect, " center=", solo_rect.get_center())
		await _click_at(solo_rect.get_center())
		await _wait(8)
		ui._on_mode(0)
		ui._on_diff(1)
		await _wait(4)
		var stereo_rect: Rect2 = ui._mode_hots[2].get_global_rect()
		print("CLICK_STEREO rect=", stereo_rect, " center=", stereo_rect.get_center())
		await _click_at(stereo_rect.get_center())
		await _wait(10)
		_dump_menu(ui, "AFTER_CLICK_STEREO_" + tag)
		_assert_stereo(ui, tag)
		_save(abs_out, "03_stereo_%s.png" % tag)

		# extra click sanity: classic / mid / four / kam centers should not be wildly off
		# restore default then click CLASSIC (already selected) and MID
		ui.debug_set_player(0)
		ui._on_mode(2)
		ui.debug_open_school()
		await _wait(6)
		var classic_rect: Rect2 = ui._mode_hots[0].get_global_rect()
		print("CLICK_CLASSIC rect=", classic_rect, " center=", classic_rect.get_center())
		await _click_at(classic_rect.get_center())
		await _wait(8)
		if ui._mode != 0:
			push_error("FAIL %s click CLASSIC did not select classic, mode=%s" % [tag, str(ui._mode)])
			_failed = true
		else:
			print("CLICK_CLASSIC_OK ", tag)
		var mid_rect: Rect2 = ui._diff_hots[1].get_global_rect()
		print("CLICK_MID rect=", mid_rect, " center=", mid_rect.get_center())
		await _click_at(mid_rect.get_center())
		await _wait(8)
		if ui._diff != 1 or not ui._diff_sel[1].visible:
			push_error("FAIL %s click MID did not select mid, diff=%s sel=%s" % [tag, str(ui._diff), str(ui._diff_sel[1].visible)])
			_failed = true
		else:
			print("CLICK_MID_OK ", tag)

	if _failed:
		push_error("SHOT_SCHOOL_MENU_TRY6_20261121_FAIL")
		quit(1)
	print("SHOT_SCHOOL_MENU_TRY6_20261121_OK ", abs_out)
	quit(0)


func _assert_default(ui: Control, tag: String) -> void:
	if ui._player != 0 or ui._mode != 0 or ui._diff != 1:
		push_error("FAIL %s default state player/mode/diff = %s/%s/%s" % [tag, str(ui._player), str(ui._mode), str(ui._diff)])
		_failed = true
	_assert_sel(ui, tag, "default", [true, false], [true, false, false, false], [false, true, false], false)


func _assert_duo(ui: Control, tag: String) -> void:
	if ui._player != 1:
		push_error("FAIL %s duo click/state player=%s" % [tag, str(ui._player)])
		_failed = true
	_assert_sel(ui, tag, "duo", [false, true], [true, false, false, false], [false, false, false], true)


func _assert_stereo(ui: Control, tag: String) -> void:
	if ui._mode != 2:
		push_error("FAIL %s stereo click/state mode=%s" % [tag, str(ui._mode)])
		_failed = true
	if ui._player != 0:
		push_error("FAIL %s stereo expected solo player=%s" % [tag, str(ui._player)])
		_failed = true
	_assert_sel(ui, tag, "stereo", [true, false], [false, false, true, false], [false, true, false], false)


func _assert_sel(ui: Control, tag: String, label: String, player_vis: Array, mode_vis: Array, diff_vis: Array, dim_all: bool) -> void:
	for i in 2:
		if ui._player_sel[i].visible != player_vis[i]:
			push_error("FAIL %s %s player_sel[%s] visible=%s expected=%s" % [tag, label, str(i), str(ui._player_sel[i].visible), str(player_vis[i])])
			_failed = true
	for i in 4:
		if ui._mode_sel[i].visible != mode_vis[i]:
			push_error("FAIL %s %s mode_sel[%s] visible=%s expected=%s" % [tag, label, str(i), str(ui._mode_sel[i].visible), str(mode_vis[i])])
			_failed = true
	for i in 3:
		if ui._diff_sel[i].visible != diff_vis[i]:
			push_error("FAIL %s %s diff_sel[%s] visible=%s expected=%s" % [tag, label, str(i), str(ui._diff_sel[i].visible), str(diff_vis[i])])
			_failed = true
		if ui._diff_dim[i].visible != dim_all:
			push_error("FAIL %s %s diff_dim[%s] visible=%s expected=%s" % [tag, label, str(i), str(ui._diff_dim[i].visible), str(dim_all)])
			_failed = true


func _apply_vp(ui: Control, vp: Vector2i) -> void:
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
	ui.size = Vector2(vp)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size = Vector2(vp)
	if ui.has_method("_layout_art"):
		ui._layout_art()
	await _wait(12)
	# Re-assert size in case _ready-time flow window tried to snap back.
	if win:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		win.content_scale_size = Vector2i(0, 0)
		win.size = vp
	DisplayServer.window_set_size(vp)
	ui.size = Vector2(vp)
	ui._layout_art()
	await _wait(8)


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
	var psel := ""
	for p in ui._player_sel:
		psel += "1" if p.visible else "0"
	var msel := ""
	for p in ui._mode_sel:
		msel += "1" if p.visible else "0"
	var tex_path := ""
	if ui._art_tex and ui._art_tex.texture:
		tex_path = str(ui._art_tex.texture.resource_path)
	print(tag, " screen=", ui._screen, " player=", ui._player, " mode=", ui._mode, " diff=", ui._diff,
		" tex=", tex_path, " psel=", psel, " msel=", msel, " dsel=", sel, " dim=", dim, " ", _win_size())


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


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _win_size() -> String:
	var win := root as Window
	if win:
		return "%dx%d scale=%s mode=%s" % [win.size.x, win.size.y, str(win.content_scale_size), str(win.content_scale_mode)]
	return "no-win"


func _save(abs_out: String, fname: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	var path := abs_out.path_join(fname)
	img.save_png(path)
	print("SHOT ", fname, " ", img.get_width(), "x", img.get_height(), " format=", img.get_format())
	if fname.begins_with("01_") or fname.begins_with("02_") or fname.begins_with("03_"):
		if fname.find("1280x720") >= 0 and (img.get_width() != 1280 or img.get_height() != 720):
			push_error("FAIL unexpected 1280 shot size %sx%s for %s" % [str(img.get_width()), str(img.get_height()), fname])
			_failed = true
		if fname.find("1600x900") >= 0 and (img.get_width() != 1600 or img.get_height() != 900):
			push_error("FAIL unexpected 1600 shot size %sx%s for %s" % [str(img.get_width()), str(img.get_height()), fname])
			_failed = true
