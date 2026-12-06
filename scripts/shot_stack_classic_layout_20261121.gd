## Visual evidence 2026-11-21: stack classic HUD, Jacky 4x4 board, lishu, stacks.
## Native window shots at 1280x800 and 1600x900. Never force color_assigned on opening.
extends SceneTree

const OUT_REL := "res://Docs/screenshots/stack_classic_layout_board_20261121"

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

	for vp in [Vector2i(1600, 900), Vector2i(1280, 800)]:
		_resize(vp)
		await _opening(vp)
		await _after_flip(vp, MangqiPiece.ColorSide.RED)
		await _after_flip(vp, MangqiPiece.ColorSide.BLACK)

	print("SHOT_STACK_CLASSIC_LAYOUT_20261121_OK")
	quit(0)

func _stack_ui_from_school(char_id: int, vp: Vector2i) -> Control:
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home.size = Vector2(vp)
	root.add_child(home)
	# mode 2 = 立體盲棋; solo; mid difficulty unused for stack
	home.start_school_flow_match(2, false, 1, char_id, -1)
	await _wait(14)
	var ui = home._stack_match_ui
	if ui == null:
		push_error("SHOT_FAIL no stack HUD")
		return null
	if ui._ai_timer:
		ui._ai_timer.stop()
	return ui

func _opening(vp: Vector2i) -> void:
	await _clear()
	var ui: Control = await _stack_ui_from_school(MangqiCornerCast.Id.AJI, vp)
	if ui == null:
		return
	if ui.session != null and ui.session.rules != null and ui.session.rules.color_assigned:
		push_error("SHOT_FAIL opening already color-assigned (do not force)")
	await _save("01_school_solo_opening_blue_%s.png" % _tag(vp))

func _after_flip(vp: Vector2i, want_color: int) -> void:
	# Try several seeds until the first flip reveals want_color. Never pre-assign.
	var tag := "red" if want_color == int(MangqiPiece.ColorSide.RED) else "black"
	for seed in range(1, 40):
		await _clear()
		var ui: Control = await _stack_ui_from_school(MangqiCornerCast.Id.AJI, vp)
		if ui == null:
			return
		if ui.session:
			ui.session.rng.seed = seed
		# Restart so the seed applies to the deal (start already ran; re-deal).
		ui.session.rng.seed = seed
		ui._start_new()
		await _wait(8)
		if ui._ai_timer:
			ui._ai_timer.stop()
		if ui.session.rules.color_assigned:
			continue
		var picked: MangqiStackMove = null
		for mv in ui.session.rules.get_legal_moves():
			var move := mv as MangqiStackMove
			if move == null or not move.is_flip():
				continue
			var top: MangqiPiece = ui.session.rules.board.top_at(move.from_x, move.from_y)
			if top != null and int(top.color) == want_color:
				picked = move
				break
		if picked == null:
			continue
		ui._try_move(picked)
		if ui._ai_timer:
			ui._ai_timer.stop()
		await _wait(10)
		await _save("02_after_first_flip_%s_%s.png" % [tag, _tag(vp)])
		return
	push_error("SHOT_FAIL could not find first-flip " + tag)
