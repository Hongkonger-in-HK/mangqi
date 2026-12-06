## Headless logic smoke for school menu try6: load new art and walk the three menu states.
## Screenshot work stays in shot_home_flow_menu_try6_20261121.gd (not headless).
extends SceneTree

var _failed := false

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var ui_script: Script = load("res://scripts/ui/home_flow.gd")
	if ui_script == null:
		push_error("FAIL cannot load home_flow.gd")
		quit(1)
		return
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size = Vector2(1280, 720)
	root.add_child(ui)
	for _i in 16:
		await process_frame
	ui.size = Vector2(1280, 720)
	if ui.has_method("_layout_art"):
		ui._layout_art()
	for _j in 8:
		await process_frame

	print("MENU_TEX_PATH=", ui.MENU_TEX_PATH)
	if ui.MENU_TEX_PATH != "res://assets/ui/home_map/Jacky-school-menu-title-rim-try6-20261121.png":
		push_error("FAIL MENU_TEX_PATH=%s" % ui.MENU_TEX_PATH)
		_failed = true
	if ui._menu_tex == null:
		push_error("FAIL _menu_tex is null")
		_failed = true
	else:
		print("MENU_TEX_LOADED path=", ui._menu_tex.resource_path, " size=", ui._menu_tex.get_width(), "x", ui._menu_tex.get_height())
		if ui._menu_tex.get_width() != 2754 or ui._menu_tex.get_height() != 1536:
			push_error("FAIL menu tex size %sx%s, expected 2754x1536" % [str(ui._menu_tex.get_width()), str(ui._menu_tex.get_height())])
			_failed = true
		if not str(ui._menu_tex.resource_path).ends_with("Jacky-school-menu-title-rim-try6-20261121.png"):
			push_error("FAIL loaded path %s" % ui._menu_tex.resource_path)
			_failed = true

	# Official menu path must remain a different file and still exist.
	var official := "res://assets/ui/home_map/Jacky-school-menu-title-20261114.png"
	if not FileAccess.file_exists(official):
		push_error("FAIL official menu file missing")
		_failed = true

	ui.debug_set_player(0)
	ui._on_mode(0)
	ui._on_diff(1)
	ui.debug_open_school()
	for _a in 10:
		await process_frame
	_check("default", ui, 0, 0, 1, [true, false], [true, false, false, false], [false, true, false], false)
	if ui._art_tex == null or ui._art_tex.texture != ui._menu_tex:
		push_error("FAIL school screen is not showing menu tex")
		_failed = true

	ui.debug_set_player(1)
	ui.debug_open_school()
	for _b in 8:
		await process_frame
	_check("duo", ui, 1, 0, 1, [false, true], [true, false, false, false], [false, false, false], true)

	# clicks: from default, click duo / solo / stereo
	ui.debug_set_player(0)
	ui._on_mode(0)
	ui._on_diff(1)
	ui.debug_open_school()
	for _c in 8:
		await process_frame
	await _click_at(ui._player_hots[1].get_global_rect().get_center())
	for _d in 8:
		await process_frame
	_check("click-duo", ui, 1, 0, 1, [false, true], [true, false, false, false], [false, false, false], true)

	await _click_at(ui._player_hots[0].get_global_rect().get_center())
	for _e in 8:
		await process_frame
	ui._on_diff(1)
	await _click_at(ui._mode_hots[2].get_global_rect().get_center())
	for _f in 8:
		await process_frame
	_check("click-stereo", ui, 0, 2, 1, [true, false], [false, false, true, false], [false, true, false], false)

	# API stereo (same expected flags)
	ui.debug_set_player(0)
	ui._on_mode(2)
	ui._on_diff(1)
	ui.debug_open_school()
	for _g in 8:
		await process_frame
	_check("api-stereo", ui, 0, 2, 1, [true, false], [false, false, true, false], [false, true, false], false)

	if _failed:
		push_error("SMOKE_SCHOOL_MENU_TRY6_20261121_FAIL")
		quit(1)
	print("SMOKE_SCHOOL_MENU_TRY6_20261121_OK")
	quit(0)


func _check(label: String, ui: Control, player: int, mode: int, diff: int, pvis: Array, mvis: Array, dvis: Array, dim_all: bool) -> void:
	print("STATE ", label, " player=", ui._player, " mode=", ui._mode, " diff=", ui._diff, " screen=", ui._screen)
	if ui._screen != ui.Screen.SCHOOL:
		push_error("FAIL %s not on SCHOOL screen=%s" % [label, str(ui._screen)])
		_failed = true
	if ui._player != player or ui._mode != mode or ui._diff != diff:
		push_error("FAIL %s got player/mode/diff %s/%s/%s expected %s/%s/%s" % [label, str(ui._player), str(ui._mode), str(ui._diff), str(player), str(mode), str(diff)])
		_failed = true
	for i in 2:
		if ui._player_sel[i].visible != pvis[i]:
			push_error("FAIL %s player_sel[%s]=%s expected=%s" % [label, str(i), str(ui._player_sel[i].visible), str(pvis[i])])
			_failed = true
	for i in 4:
		if ui._mode_sel[i].visible != mvis[i]:
			push_error("FAIL %s mode_sel[%s]=%s expected=%s" % [label, str(i), str(ui._mode_sel[i].visible), str(mvis[i])])
			_failed = true
	for i in 3:
		if ui._diff_sel[i].visible != dvis[i]:
			push_error("FAIL %s diff_sel[%s]=%s expected=%s" % [label, str(i), str(ui._diff_sel[i].visible), str(dvis[i])])
			_failed = true
		if ui._diff_dim[i].visible != dim_all:
			push_error("FAIL %s diff_dim[%s]=%s expected=%s" % [label, str(i), str(ui._diff_dim[i].visible), str(dim_all)])
			_failed = true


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
