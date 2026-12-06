## Visual evidence 2026-11-21: 冚棋經典 HUD、Jacky 淺木象棋盤、隸書、揭棋。
## Native window shots at 1280×800 and 1600×900. Also 1280×720 self-check. Not web letterbox.
extends SceneTree

const OUT_REL := "res://Docs/screenshots/kam_classic_layout_board_20261121"

func _init() -> void:
	call_deferred("_run")

func _wait(n: int = 6) -> void:
	for _i in n:
		await process_frame

func _resize(vp: Vector2i) -> void:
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

func _clear() -> void:
	for c in root.get_children():
		c.queue_free()
	await _wait(4)

func _save(name: String) -> void:
	await _wait(12)
	var abs_out := ProjectSettings.globalize_path(OUT_REL)
	DirAccess.make_dir_recursive_absolute(abs_out)
	var path := abs_out.path_join(name)
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", name, " ", img.get_width(), "x", img.get_height())

func _tag(vp: Vector2i) -> String:
	return "%dx%d" % [vp.x, vp.y]

func _run() -> void:
	MangqiArtTheme.ensure_ui_font()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REL))

	for vp in [Vector2i(1600, 900), Vector2i(1280, 800), Vector2i(1280, 720)]:
		_resize(vp)
		await _opening(vp)
		await _after_reveal(vp)

	print("SHOT_KAM_CLASSIC_LAYOUT_20261121_OK")
	quit(0)

func _kam_ui_from_school(char_id: int, vp: Vector2i) -> Control:
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home.size = Vector2(vp)
	root.add_child(home)
	# mode 3 = 冚棋; solo; mid difficulty
	home.start_school_flow_match(3, false, 1, char_id, -1)
	await _wait(14)
	var ui = home._kam_match_ui
	if ui == null:
		push_error("SHOT_FAIL no 冚棋 HUD")
		return null
	if ui._ai_timer:
		ui._ai_timer.stop()
	# Keep the native shot at the requested size (school flow may have requested 1280×800 battle).
	_resize(vp)
	if home:
		home.size = Vector2(vp)
	if ui:
		ui.size = Vector2(vp)
		if ui.has_method("_apply_classic_hud_metrics"):
			ui._apply_classic_hud_metrics()
	await _wait(8)
	return ui

func _opening(vp: Vector2i) -> void:
	await _clear()
	var ui: Control = await _kam_ui_from_school(MangqiCornerCast.Id.AJI, vp)
	if ui == null:
		return
	if ui._ai_timer:
		ui._ai_timer.stop()
	await _save("01_school_solo_opening_%s.png" % _tag(vp))

func _after_reveal(vp: Vector2i) -> void:
	await _clear()
	var ui: Control = await _kam_ui_from_school(MangqiCornerCast.Id.AJI, vp)
	if ui == null:
		return
	if ui._ai_timer:
		ui._ai_timer.stop()
	# Deterministic reveal: red 兵位 (0,6) → (0,5).
	if ui.session and ui.session.rng:
		ui.session.rng.seed = 42
	ui._start_new()
	await _wait(8)
	if ui._ai_timer:
		ui._ai_timer.stop()
	var mv := MangqiKamMove.new(0, 6, 0, 5)
	if ui.session != null and ui.session.rules != null and ui.session.rules.is_legal(mv):
		ui._try_move(mv)
	if ui._ai_timer:
		ui._ai_timer.stop()
	await _wait(10)
	await _save("02_after_reveal_%s.png" % _tag(vp))
