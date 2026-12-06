## xvfb native shots: school 冚棋 高／中 opening, plus mate-in-1 and 2-ply tactic boards.
extends SceneTree

const OUT_REL := "res://Docs/screenshots/kam_ai_high_mid_20261122"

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

func _run() -> void:
	MangqiArtTheme.ensure_ui_font()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REL))
	var vp := Vector2i(1600, 900)
	_resize(vp)
	await _school_opening(vp, 0, "01_school_kam_high_opening_1600x900.png")
	await _school_opening(vp, 1, "02_school_kam_mid_opening_1600x900.png")
	await _constructed(vp, _mate_in_one_board(), int(MangqiKamSession.AiLevel.HARD), int(MangqiKamSession.AiLevel.GEMINI), "03_mate_in_one_high_mid_1600x900.png", "將死 1 步（高／中都應選殺）")
	await _constructed(vp, _deeper_board(), int(MangqiKamSession.AiLevel.HARD), int(MangqiKamSession.AiLevel.GEMINI), "04_deeper_tactic_high_vs_mid_1600x900.png", "2 層丟車誘著：中吃卒、高不吃")
	print("SHOT_KAM_AI_HIGH_MID_20261122_OK")
	quit(0)

func _school_opening(vp: Vector2i, diff: int, filename: String) -> void:
	await _clear()
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home.size = Vector2(vp)
	root.add_child(home)
	home.start_school_flow_match(3, false, diff, MangqiCornerCast.Id.AJI, -1)
	await _wait(14)
	var ui = home._kam_match_ui
	if ui == null:
		push_error("SHOT_FAIL no 冚棋 HUD diff=%s" % diff)
		return
	if ui._ai_timer:
		ui._ai_timer.stop()
	_resize(vp)
	home.size = Vector2(vp)
	ui.size = Vector2(vp)
	if ui.has_method("_apply_classic_hud_metrics"):
		ui._apply_classic_hud_metrics()
	var lab := _banner("%s　學校冚棋（測試版）" % ("高" if diff == 0 else "中"))
	ui.add_child(lab)
	await _wait(8)
	await _save(filename)

func _constructed(vp: Vector2i, rules: MangqiKamRules, level_h: int, level_m: int, filename: String, title: String) -> void:
	await _clear()
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home.size = Vector2(vp)
	root.add_child(home)
	home.start_school_flow_match(3, false, 0, MangqiCornerCast.Id.AJI, -1)
	await _wait(14)
	var ui = home._kam_match_ui
	if ui == null or ui.session == null:
		push_error("SHOT_FAIL no 冚棋 HUD for constructed")
		return
	if ui._ai_timer:
		ui._ai_timer.stop()
	ui.session.rules = rules
	ui.session.has_started = true
	if ui._board:
		ui._board.set_board(rules.board)
		ui._board.refresh()
	var ah := MangqiKamAi.new()
	ah.level = level_h
	ah.rng.seed = 21
	var am := MangqiKamAi.new()
	am.level = level_m
	am.rng.seed = 21
	var mh: MangqiKamMove = ah.choose_move(rules)
	var mm: MangqiKamMove = am.choose_move(rules)
	var hs: Array = []
	if mh:
		hs.append(Vector2i(mh.to_x, mh.to_y))
		ui._board.set_selected(Vector2i(mh.from_x, mh.from_y))
	if mm and (mh == null or mm.from_x != mh.from_x or mm.from_y != mh.from_y or mm.to_x != mh.to_x or mm.to_y != mh.to_y):
		hs.append(Vector2i(mm.to_x, mm.to_y))
	ui._board.set_highlights(hs)
	ui._board.refresh()
	var lab := _banner("%s\n高選著：%s　　中選著：%s" % [title, _mlabel(mh), _mlabel(mm)])
	lab.size = Vector2(1600, 96)
	ui.add_child(lab)
	_resize(vp)
	home.size = Vector2(vp)
	ui.size = Vector2(vp)
	await _wait(10)
	await _save(filename)

func _banner(text: String) -> Label:
	var lab := Label.new()
	lab.text = text
	lab.position = Vector2(16, 8)
	lab.size = Vector2(1560, 64)
	lab.add_theme_font_size_override("font_size", 28)
	lab.add_theme_color_override("font_color", Color(0.1, 0.08, 0.05, 1))
	lab.add_theme_color_override("font_outline_color", Color(1, 0.96, 0.86, 1))
	lab.add_theme_constant_override("outline_size", 8)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.z_index = 80
	return lab

func _mlabel(mv: MangqiKamMove) -> String:
	if mv == null:
		return "（無）"
	return "(%d,%d)→(%d,%d)" % [mv.from_x, mv.from_y, mv.to_x, mv.to_y]

func _fresh() -> MangqiKamRules:
	var r := MangqiKamRules.new()
	r.board.clear()
	MangqiKamPiece.reset_id_counter()
	r.side_to_move = MangqiKamPiece.ColorSide.RED
	r.outcome = MangqiWinCondition.Outcome.NONE
	return r

func _put(r: MangqiKamRules, x: int, y: int, t: MangqiKamPiece.Type, side: int, revealed: bool) -> void:
	var p := MangqiKamPiece.new(t, side as MangqiKamPiece.ColorSide, revealed)
	p.start_x = x
	p.start_y = y
	r.board.set_piece(x, y, p)

func _mate_in_one_board() -> MangqiKamRules:
	var r := _fresh()
	_put(r, 5, 9, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 4, 0, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true)
	_put(r, 0, 2, MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 8, 1, MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 6, 2, MangqiKamPiece.Type.HORSE, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 7, 5, MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 7, 4, MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.BLACK, true)
	return r

func _deeper_board() -> MangqiKamRules:
	var r := _fresh()
	_put(r, 5, 9, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 3, 0, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true)
	_put(r, 0, 7, MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 1, 5, MangqiKamPiece.Type.HORSE, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 2, 6, MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 2, 8, MangqiKamPiece.Type.HORSE, MangqiKamPiece.ColorSide.BLACK, true)
	_put(r, 2, 3, MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.BLACK, true)
	return r
