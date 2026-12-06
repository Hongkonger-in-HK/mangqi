## Visual evidence 2026-11-22：將已選時，對方兵格沒有合法踏標（人類也走不了）。
## Native xvfb window shots. Not headless, not web letterbox.
extends SceneTree

const OUT_REL := "res://Docs/screenshots/difficulty_no_sac_stack_landing_20261122"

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
	await _wait(14)
	var abs_out := ProjectSettings.globalize_path(OUT_REL)
	DirAccess.make_dir_recursive_absolute(abs_out)
	var path := abs_out.path_join(name)
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", name, " ", img.get_width(), "x", img.get_height())

func _tag(vp: Vector2i) -> String:
	return "%dx%d" % [vp.x, vp.y]

func _install_position(ui: Control) -> bool:
	if ui == null or ui.session == null or ui.session.rules == null:
		push_error("SHOT_FAIL no session")
		return false
	if ui._ai_timer:
		ui._ai_timer.stop()
	var r: MangqiStackRules = ui.session.rules
	r.board.clear()
	MangqiPiece.reset_id_counter()
	# (1,1) 紅將在 h=2，可同層踏到 (2,1) 黑兵（規則禁止）與 (1,2) 己車（允許）。
	r.board.push_top(1, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(1, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(2, 1, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, true))
	r.board.push_top(2, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	r.board.push_top(1, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(1, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(0, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(3, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	r.color_assigned = true
	r.side_to_move = MangqiPiece.ColorSide.RED
	r.plies_played = 4
	r.outcome = MangqiWinCondition.Outcome.NONE
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.has_started = true
	if ui._board:
		ui._board.set_board(r.board)
		ui._board.refresh()
	# 確認規則：踏兵不合法、踏己車合法。
	var bad := MangqiStackMove.new(MangqiStackMove.Kind.STEP, 1, 1, 2, 1)
	var good := MangqiStackMove.new(MangqiStackMove.Kind.STEP, 1, 1, 1, 2)
	if r.is_legal(bad):
		push_error("SHOT_FAIL 將踏兵仍合法")
		return false
	if not r.is_legal(good):
		push_error("SHOT_FAIL 將踏己車應合法")
		return false
	ui._on_cell(1, 1)
	if ui._board:
		var marks: Array = ui._board.highlights
		var has_soldier := false
		var has_own := false
		for c in marks:
			var cell: Vector2i = c
			if cell.x == 2 and cell.y == 1:
				has_soldier = true
			if cell.x == 1 and cell.y == 2:
				has_own = true
		print("SHOT_MARKS soldier=", has_soldier, " own_chariot=", has_own, " all=", marks)
		if has_soldier:
			push_error("SHOT_FAIL highlight on enemy soldier")
			return false
		if not has_own:
			push_error("SHOT_FAIL missing highlight on own chariot")
			return false
	if ui.has_method("_refresh_hud"):
		ui._refresh_hud()
	return true

func _note(ui: Control, vp: Vector2i) -> void:
	var lab := Label.new()
	lab.name = "ShotLandingNote"
	lab.text = "已選紅將：對方兵無合法踏標；己方車有標。"
	lab.add_theme_font_size_override("font_size", 22 if vp.x >= 1600 else 18)
	lab.add_theme_color_override("font_color", Color(0.15, 0.08, 0.02))
	lab.add_theme_color_override("font_outline_color", Color(1, 0.97, 0.9))
	lab.add_theme_constant_override("outline_size", 4)
	lab.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lab.offset_left = 24
	lab.offset_right = -24
	lab.offset_top = 8
	lab.offset_bottom = 44
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(lab)
	lab.z_index = 80

func _run() -> void:
	MangqiArtTheme.ensure_ui_font()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REL))
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	for vp in [Vector2i(1600, 900), Vector2i(1280, 800), Vector2i(1280, 720)]:
		_resize(vp)
		await _clear()
		var home: Control = home_script.new()
		home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		home.size = Vector2(vp)
		root.add_child(home)
		home.start_school_flow_match(2, false, 0, MangqiCornerCast.Id.AJI, -1)
		await _wait(16)
		var ui = home._stack_match_ui
		if ui == null:
			push_error("SHOT_FAIL no stack HUD")
			quit(1)
			return
		if ui._ai_timer:
			ui._ai_timer.stop()
		_resize(vp)
		home.size = Vector2(vp)
		ui.size = Vector2(vp)
		if not _install_position(ui):
			quit(1)
			return
		_note(ui, vp)
		await _wait(16)
		await _save("01_general_cannot_step_enemy_soldier_%s.png" % _tag(vp))
	print("SHOT_STACK_LANDING_NO_GEN_ON_SOLDIER_20261122_OK")
	quit(0)
