## Smoke: classic Gemini-4 HUD layout, trays, clock, options, skills, wiring.
extends SceneTree

const OK := "SMOKE_CLASSIC_HUD_GEMINI4_OK"
const FAIL := "SMOKE_CLASSIC_HUD_GEMINI4_FAIL"

func _fail(msg: String) -> void:
	push_error(FAIL + ": " + msg)
	print(FAIL + ": " + msg)
	quit(1)

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

func _init() -> void:
	call_deferred("_run")

func _wait(n: int = 4) -> void:
	for _i in n:
		await process_frame

func _run() -> void:
	MangqiArtTheme.ensure_ui_font()
	_test_rules_and_colors()
	_test_tray_data_and_visual()
	await _test_main_hud()
	await _test_home_return()
	print(OK)
	quit(0)

func _test_rules_and_colors() -> void:
	var summary: String = MangqiClassicHudChrome.rules_summary()
	_assert(summary.find("吃將不終局") >= 0, "rules missing 吃將不終局")
	_assert(summary.find("僅材料") >= 0, "rules missing 僅材料")
	_assert(summary.find("鄰格") >= 0, "rules missing 鄰格")
	_assert(summary.find("不可吃暗") >= 0, "rules missing 不可吃暗")
	_assert(summary.find("40") >= 0, "rules missing 40")
	# Button colours must not be confusable (resign red, draw yellow, options green).
	var r: Color = MangqiClassicHudChrome.BTN_RESIGN
	var y: Color = MangqiClassicHudChrome.BTN_DRAW
	var g: Color = MangqiClassicHudChrome.BTN_OPTIONS
	_assert(r.r > 0.7 and r.r > r.g and r.r > r.b, "resign not red")
	_assert(y.r > 0.7 and y.g > 0.5 and y.b < 0.4, "draw not yellow")
	_assert(g.g > g.r and g.g > g.b and g.g > 0.45, "options not green")
	_assert(r != y and y != g and r != g, "button colours collide")
	_assert(MangqiClassicHudChrome.format_clock(83) == "01:23", "clock format 01:23")
	_assert(MangqiClassicHudChrome.format_clock(0) == "00:00", "clock format 00:00")
	_assert(MangqiClassicHudChrome.classic_skill_label(MangqiCornerCast.Id.AJI) == "窺車", "aji label")
	_assert(MangqiClassicHudChrome.classic_skill_label(MangqiCornerCast.Id.JINJIN) == "棋力", "jinjin label")
	_assert(MangqiClassicHudChrome.classic_skill_label(MangqiCornerCast.Id.LETIAN) == "強運", "letian label")
	_assert(MangqiClassicHudChrome.classic_skill_label(MangqiCornerCast.Id.LONGGE) == "回棋（每局 1）", "longge label")
	_assert(MangqiClassicHudChrome.classic_skill_label(-1) == "", "invalid skill is empty not 無技能")
	for _id in MangqiClassicHudChrome.CHAR_ART.keys():
		var _p: String = str(MangqiClassicHudChrome.CHAR_ART[_id])
		_assert(_p.find("classic_hud_busts") >= 0, "HUD bust must not use login/home characters/ path: %s" % _p)
		_assert(_p.find("assets/ui/characters/") < 0, "login/home characters/ must stay untouched: %s" % _p)
	_assert(str(MangqiClassicHudChrome.BG_ART_PATH).find("Gemini-hud-bg-classic-blur.png") >= 0, "BG must prefer v3 soft-focus plate")
	_assert(str(MangqiClassicHudChrome.BG_ART_FALLBACK_PATH).find("Gemini-hud-bg-classic.png") >= 0, "sharp v2 plate stays as fallback only")
	_assert(str(MangqiClassicHudChrome.BG_ART_FALLBACK_PATH) != str(MangqiClassicHudChrome.BG_ART_PATH), "do not overwrite v2 background path")
	_assert(str(MangqiClassicHudChrome.HUD_DISPLAY_FONT_PATH).find("mangqi-ui-yuan-heavy-subset.ttf") >= 0, "classic HUD must use rounded heavy face")
	_assert(MangqiClassicHudChrome.display_font() != null, "rounded heavy subset must load")
	_assert(FileAccess.file_exists(ProjectSettings.globalize_path(MangqiClassicHudChrome.HUD_DISPLAY_FONT_PATH)), "rounded heavy subset file")
	_assert(str(MangqiClassicHudChrome.BTN_ART_RESIGN).find("Gemini-hud-btn-resign.png") >= 0, "resign art path")
	_assert(str(MangqiClassicHudChrome.BTN_ART_DRAW).find("Gemini-hud-btn-draw.png") >= 0, "draw art path")
	_assert(str(MangqiClassicHudChrome.BTN_ART_OPTIONS).find("Gemini-hud-btn-options.png") >= 0, "options art path")
	_assert(str(MangqiClassicHudChrome.BTN_ART_ACTION).find("Gemini-hud-btn-action.png") >= 0, "action art path")
	_assert(str(MangqiClassicHudChrome.SKILL_ART_ORANGE).ends_with("Gemini-hud-skill-shell-orange-v6.png"), "orange skill shell must be the v6 file")
	_assert(str(MangqiClassicHudChrome.SKILL_ART_PURPLE).ends_with("Gemini-hud-skill-shell-purple-v6.png"), "purple skill shell must be the v6 file")
	_assert(FileAccess.file_exists(ProjectSettings.globalize_path(MangqiClassicHudChrome.BTN_ART_RESIGN)), "resign art file")
	_assert(FileAccess.file_exists(ProjectSettings.globalize_path(MangqiClassicHudChrome.BTN_ART_DRAW)), "draw art file")
	_assert(FileAccess.file_exists(ProjectSettings.globalize_path(MangqiClassicHudChrome.BTN_ART_OPTIONS)), "options art file")
	_assert(FileAccess.file_exists(ProjectSettings.globalize_path(MangqiClassicHudChrome.BTN_ART_ACTION)), "action art file")
	_assert(FileAccess.file_exists(ProjectSettings.globalize_path(MangqiClassicHudChrome.SKILL_ART_ORANGE)), "orange skill shell file")
	_assert(FileAccess.file_exists(ProjectSettings.globalize_path(MangqiClassicHudChrome.SKILL_ART_PURPLE)), "purple skill shell file")
	# v5 overrides v4 "almost avatar height": shrink the badge so it no longer
	# presses onto the board, but keep it a substantial candy (not a tiny tag).
	_assert(MangqiClassicHudChrome.SZ_ACTION == 120, "行動 must stay at the v5 shrink (120), not revert toward ~210")
	_assert(MangqiClassicHudChrome.SZ_ACTION < 210, "行動 must be clearly smaller than v4 210")
	_assert(MangqiClassicHudChrome.SZ_ACTION < MangqiClassicHudChrome.SZ_AVATAR, "行動 must be smaller than the avatar")
	_assert(MangqiClassicHudChrome.SZ_ACTION >= 112, "行動 must remain a substantial badge, not a tiny tag")
	_assert(MangqiClassicHudChrome.SZ_SKILL_FONT == MangqiClassicHudChrome.SZ_TOP_BTN_FONT, "skill font must match mid-top 認輸/求和/選項 grade")
	_assert(MangqiClassicHudChrome.SZ_SKILL_OUTLINE == MangqiClassicHudChrome.SZ_TOP_BTN_OUTLINE, "skill outline must match mid-top buttons")
	# v6: flatter / wider than the tall v5 320×138 candy, matching the draft pair.
	_assert(MangqiClassicHudChrome.SZ_SKILL.x > 320.0, "skill shell must be wider than v5 320")
	_assert(MangqiClassicHudChrome.SZ_SKILL.y < 138.0, "skill shell must be flatter than v5 138")
	_assert(MangqiClassicHudChrome.SZ_SKILL.x >= 380.0, "skill shell must keep the draft-like width (~392 visible)")
	_assert(MangqiClassicHudChrome.SZ_SKILL.y <= 115.0, "skill shell must stay much flatter than the v5 box")
	_assert(MangqiClassicHudChrome.SZ_SKILL.x / MangqiClassicHudChrome.SZ_SKILL.y > 3.0, "skill aspect must be flatter than v5 ~2.3")

func _full_roster(color: int) -> Array:
	var pieces: Array = []
	var counts := {
		MangqiPiece.Type.GENERAL: 1,
		MangqiPiece.Type.CHARIOT: 2,
		MangqiPiece.Type.HORSE: 2,
		MangqiPiece.Type.CANNON: 2,
		MangqiPiece.Type.ADVISOR: 2,
		MangqiPiece.Type.ELEPHANT: 2,
		MangqiPiece.Type.SOLDIER: 5,
	}
	var order: Array = [
		MangqiPiece.Type.GENERAL,
		MangqiPiece.Type.CHARIOT,
		MangqiPiece.Type.HORSE,
		MangqiPiece.Type.CANNON,
		MangqiPiece.Type.ADVISOR,
		MangqiPiece.Type.ELEPHANT,
		MangqiPiece.Type.SOLDIER,
	]
	for t in order:
		for _i in int(counts[t]):
			pieces.append({"color": color, "type": t})
	return pieces

func _test_tray_data_and_visual() -> void:
	var tray_script: Script = load("res://scripts/ui/classic_captured_tray.gd")
	var tray = tray_script.new()
	root.add_child(tray)
	tray.size = Vector2(200, 360)
	# _ready is deferred relative to add_child in this same frame; call build if needed after flush.
	# We'll await in the caller... this function is sync, so force _ready path:
	if tray._slots.is_empty():
		tray._build()
		tray._layout_slots()
	_assert(tray.grid_columns() == 3, "tray cols")
	_assert(tray.grid_rows() == 5, "tray rows")
	_assert(tray.visual_slot_count() == 15, "tray visual 15")
	_assert(not tray.has_overflow_badge(), "no +1 badge")
	_assert(tray.data_count() == 0, "empty start data")
	_assert(tray.painted_count() == 0, "empty start paint")

	var fifteen := _full_roster(MangqiPiece.ColorSide.BLACK)
	fifteen = fifteen.slice(0, 15)
	tray.set_captured_pieces(fifteen)
	_assert(tray.data_count() == 15, "data 15")
	_assert(tray.painted_count() == 15, "paint 15")
	_assert(tray.grid_columns() == 3 and tray.grid_rows() == 5, "still 5x3 after 15")

	var sixteen := _full_roster(MangqiPiece.ColorSide.RED)
	_assert(sixteen.size() == 16, "roster 16")
	tray.set_captured_pieces(sixteen)
	_assert(tray.data_count() == 16, "data keeps 16")
	_assert(tray.painted_count() == 15, "paints at most 15")
	_assert(tray.visual_slot_count() == 15, "still 15 slots")
	_assert(not tray.has_overflow_badge(), "still no badge at 16")
	# No +1 label in the tree
	_assert(_find_text(tray, "+1") == null, "no +1 label node")
	# At least some lishu textures painted
	var painted_tex := 0
	for s in tray._slots:
		if s["art"].visible and s["art"].texture != null:
			painted_tex += 1
	_assert(painted_tex == 15, "15 lishu textures visible, got %d" % painted_tex)
	tray.queue_free()

func _find_text(node: Node, needle: String) -> Node:
	if node is Label and str((node as Label).text).find(needle) >= 0:
		return node
	if node is Button and str((node as Button).text).find(needle) >= 0:
		return node
	for c in node.get_children():
		var f := _find_text(c, needle)
		if f:
			return f
	return null

func _style_bg(btn: Button) -> Color:
	var st = btn.get_theme_stylebox("normal")
	if st is StyleBoxFlat:
		return (st as StyleBoxFlat).bg_color
	if st is StyleBoxTexture:
		var tex: Texture2D = (st as StyleBoxTexture).texture
		if tex != null:
			var img: Image = tex.get_image()
			if img != null and not img.is_empty():
				return img.get_pixel(int(img.get_width() / 2), int(img.get_height() / 2))
	return Color(0, 0, 0, 0)

func _has_art_style(btn: Button) -> bool:
	var st = btn.get_theme_stylebox("normal")
	return st is StyleBoxTexture and (st as StyleBoxTexture).texture != null

func _rects_overlap(a: Rect2, b: Rect2, pad: float = 1.0) -> bool:
	var aa := a.grow(-pad)
	var bb := b.grow(-pad)
	return aa.intersects(bb)

func _test_main_hud() -> void:
	var vp := Vector2i(1600, 900)
	var win := root as Window
	if win:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		win.content_scale_size = Vector2i(0, 0)
		win.size = vp
	root.size = vp
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(vp)

	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(ui)
	await _wait(12)

	# Viewport / layout
	ui.size = Vector2(1600, 900)
	await _wait(6)

	_assert(ui._resign_btn != null and ui._resign_btn.text == "認輸", "resign label")
	_assert(ui._draw_btn != null and ui._draw_btn.text == "求和", "draw label 求和")
	_assert(ui._options_btn != null and ui._options_btn.text == "選項", "options label")
	_assert(_find_text(ui, "新對局") == null or (ui._overlay and _find_text(ui._overlay, "新對局") != null and not ui._overlay._rematch_btn.visible), "no top-level 新對局 during match")
	# Mid-match: rematch hidden, and 新對局 must not be a top button.
	_assert(ui._resign_btn.get_parent() == ui._draw_btn.get_parent() and ui._draw_btn.get_parent() == ui._options_btn.get_parent(), "three peer buttons")

	_assert(_has_art_style(ui._resign_btn), "resign uses Gemini candy art")
	_assert(_has_art_style(ui._draw_btn), "draw uses Gemini candy art")
	_assert(_has_art_style(ui._options_btn), "options uses Gemini candy art")
	var rc: Color = _style_bg(ui._resign_btn)
	var yc: Color = _style_bg(ui._draw_btn)
	var gc: Color = _style_bg(ui._options_btn)
	_assert(rc.r > 0.7 and rc.r > rc.g + 0.2, "resign style red, got %s" % rc)
	_assert(yc.r > 0.7 and yc.g > 0.5 and yc.b < 0.45, "draw style yellow, got %s" % yc)
	_assert(gc.g > gc.r and gc.g > gc.b, "options style green, got %s" % gc)

	# Warm background, not Style C deep.
	_assert(ui._bg != null, "warm bg present")
	var bgc: Color = ui._bg.color
	_assert(bgc.r > 0.7 and bgc.g > 0.5 and bgc.b < 0.55, "bg not warm, got %s" % bgc)
	_assert(bgc != MangqiArtTheme.BG_DEEP, "bg must not be Style C deep")

	# Clock is count-up MM:SS and ticks.
	_assert(ui._clock_label != null, "clock label")
	_assert(ui._clock_label.text == "00:00" or ui._clock_label.text.begins_with("00:"), "clock starts near 00:00 got %s" % ui._clock_label.text)
	_assert(ui._clock_running, "clock running after start_match")
	ui._clock_start_msec = Time.get_ticks_msec() - 83000
	ui._refresh_clock_label()
	_assert(ui._clock_label.text == "01:23", "clock 01:23 from elapsed, got %s" % ui._clock_label.text)
	# Real tick
	ui._start_clock()
	var t0: int = ui.elapsed_seconds()
	var deadline: int = Time.get_ticks_msec() + 1600
	while Time.get_ticks_msec() < deadline and ui.elapsed_seconds() <= t0:
		await process_frame
	_assert(ui.elapsed_seconds() > t0, "clock did not tick a second (t0=%d now=%d)" % [t0, ui.elapsed_seconds()])
	_assert(ui._clock_label.text.contains(":"), "clock still MM:SS")

	# Avatars + names + 行動 (PvAI: left player, first flip)
	ui.configure_character(MangqiCornerCast.Id.AJI, -1)
	await _wait(4)
	_assert(ui._name_left.text == "阿雞", "left name 阿雞 got %s" % ui._name_left.text)
	_assert(ui._name_right.text != "" and ui._name_right.text != "阿雞", "right has AI/difficulty name got %s" % ui._name_right.text)
	_assert(ui._action_left.visible, "行動 on left before first flip")
	_assert(not ui._action_right.visible, "行動 not on right before first flip")
	_assert(ui._avatar_left.texture != null, "left bust loaded")
	_assert(ui._avatar_right.texture == null, "PvAI right bust empty (no D0 / no auto-cast)")
	_assert(ui._skill_btn_left.visible and ui._skill_btn_left.text == "窺車", "aji skill")
	_assert(str(ui._skill_btn_left.text).find("每局") < 0, "aji label must not include （每局 1）")
	_assert(not ui._skill_btn_left.disabled, "aji skill enabled")
	_assert(not ui._skill_btn_right.visible, "PvAI right skill hidden")
	_assert(_find_text(ui, "無技能") == null, "no 無技能")
	_assert(_find_text(ui, "窺車（剩") == null, "no 窺車（剩")

	# Jinjin / Letian unusable but labelled
	ui.configure_character(MangqiCornerCast.Id.JINJIN, -1)
	await _wait(2)
	_assert(ui._skill_btn_left.visible and ui._skill_btn_left.text == "棋力", "jinjin 棋力")
	_assert(ui._skill_btn_left.disabled, "jinjin disabled")
	ui.configure_character(MangqiCornerCast.Id.LETIAN, -1)
	await _wait(2)
	_assert(ui._skill_btn_left.visible and ui._skill_btn_left.text == "強運", "letian 強運")
	_assert(ui._skill_btn_left.disabled, "letian disabled")
	ui.configure_character(MangqiCornerCast.Id.LONGGE, -1)
	await _wait(2)
	_assert(ui._skill_btn_left.text == "回棋（每局 1）", "longge label")
	_assert(not ui._skill_btn_left.disabled, "longge enabled")

	# Restore 阿雞 for trays / options shots of state
	ui.configure_character(MangqiCornerCast.Id.AJI, -1)
	await _wait(2)

	# Options: four items only, temporary layer, click-outside / toggle close.
	_assert(not ui.is_options_open(), "options start closed")
	ui._open_options()
	await _wait(4)
	_assert(ui.is_options_open(), "options open")
	var items: PackedStringArray = ui.option_item_texts()
	_assert(items.size() == 4, "options count %s" % str(items))
	_assert(items[0] == "音樂開關" and items[1] == "音效開關" and items[2] == "規則" and items[3] == "返回", "options texts %s" % str(items))
	# Audio buses + persist
	MangqiClassicHudChrome.ensure_audio_buses()
	_assert(AudioServer.get_bus_index("Music") >= 0, "Music bus")
	_assert(AudioServer.get_bus_index("SFX") >= 0, "SFX bus")
	var prefs0: Dictionary = MangqiClassicHudChrome.load_audio_prefs()
	ui._music_btn.button_pressed = false
	# toggled signal may fire from assignment; force save
	ui._on_music_toggled(false)
	var prefs1: Dictionary = MangqiClassicHudChrome.load_audio_prefs()
	_assert(bool(prefs1["music"]) == false, "music pref saved off")
	_assert(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "Music bus muted")
	ui._on_music_toggled(bool(prefs0["music"]))
	ui._close_options()
	await _wait(2)
	_assert(not ui.is_options_open(), "options closed")
	_assert(not ui._options_layer.visible, "options layer hidden")

	# Rules summary layer
	ui._on_rules_pressed()
	await _wait(2)
	_assert(ui._rules_layer.visible, "rules open")
	var rules_body := _find_text(ui._rules_layer, "吃將不終局")
	_assert(rules_body != null, "rules layer has 吃將不終局")
	ui._close_rules()
	await _wait(1)

	# 5×3 trays via board missing pieces; data 16 / paint 15
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.colors_assigned = true
	ui.session.rules.first_mover_color = MangqiPiece.ColorSide.RED
	var board: MangqiBoard = ui.session.rules.board
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and int(p.color) == int(MangqiPiece.ColorSide.BLACK):
				board.set_piece(x, y, null)
	ui._sync_classic_trays()
	await _wait(3)
	_assert(ui._tray_left.data_count() == 16, "left data 16 after eating all black, got %d" % ui._tray_left.data_count())
	_assert(ui._tray_left.painted_count() == 15, "left paints 15, got %d" % ui._tray_left.painted_count())
	_assert(ui._tray_left.grid_columns() == 3 and ui._tray_left.grid_rows() == 5, "left still 5x3")
	_assert(not ui._tray_left.has_overflow_badge(), "left no badge")
	_assert(ui._tray_right.data_count() == 0, "right empty when no red missing")

	# Partial fill on the right (a few red missing)
	var removed_red := 0
	for x2 in MangqiBoard.WIDTH:
		for y2 in MangqiBoard.HEIGHT:
			if removed_red >= 8:
				break
			var p2: MangqiPiece = board.get_piece(x2, y2)
			if p2 != null and int(p2.color) == int(MangqiPiece.ColorSide.RED):
				board.set_piece(x2, y2, null)
				removed_red += 1
	ui._sync_classic_trays()
	await _wait(2)
	_assert(ui._tray_right.data_count() == removed_red, "right data %d got %d" % [removed_red, ui._tray_right.data_count()])
	_assert(ui._tray_right.painted_count() == removed_red, "right painted")
	_assert(ui._tray_left.data_count() == 16, "left still 16 after more removals")

	# GRID_LINE_* unchanged; cell anchors still match.
	_assert(is_equal_approx(MangqiBoard2DView.GRID_LINE_LEFT, 68.14), "GRID_LINE_LEFT changed")
	_assert(is_equal_approx(MangqiBoard2DView.GRID_LINE_RIGHT, 1527.43), "GRID_LINE_RIGHT changed")
	_assert(is_equal_approx(MangqiBoard2DView.GRID_LINE_TOP, 72.17), "GRID_LINE_TOP changed")
	_assert(is_equal_approx(MangqiBoard2DView.GRID_LINE_BOTTOM, 825.84), "GRID_LINE_BOTTOM changed")
	var grid = ui._board._grid
	_assert(grid != null, "board grid")
	_assert(is_equal_approx(grid.anchor_left, MangqiBoard2DView.GRID_LINE_LEFT / MangqiBoard2DView.BOARD_ART_W), "grid anchor_left")
	_assert(is_equal_approx(grid.anchor_top, MangqiBoard2DView.GRID_LINE_TOP / MangqiBoard2DView.BOARD_ART_H), "grid anchor_top")
	_assert(is_equal_approx(grid.anchor_right, MangqiBoard2DView.GRID_LINE_RIGHT / MangqiBoard2DView.BOARD_ART_W), "grid anchor_right")
	_assert(is_equal_approx(grid.anchor_bottom, MangqiBoard2DView.GRID_LINE_BOTTOM / MangqiBoard2DView.BOARD_ART_H), "grid anchor_bottom")
	# Cell (0,0) and (7,3) sit inside the grid; order left-to-right / top-to-bottom.
	var c00 = ui._board._cells[0][0]
	var c70 = ui._board._cells[7][0]
	var c03 = ui._board._cells[0][3]
	var r00: Rect2 = c00.get_global_rect()
	var r70: Rect2 = c70.get_global_rect()
	var r03: Rect2 = c03.get_global_rect()
	var grid_r: Rect2 = grid.get_global_rect()
	_assert(grid_r.encloses(r00) or grid_r.intersects(r00), "cell 0,0 not in grid")
	_assert(r70.position.x > r00.position.x, "cells not left-to-right")
	_assert(r03.position.y > r00.position.y, "cells not top-to-bottom")

	# Overlaps at 16:9
	var av_l: Rect2 = ui._avatar_left_frame.get_global_rect()
	var av_r: Rect2 = ui._avatar_right_frame.get_global_rect()
	var tr_l: Rect2 = ui._tray_left.get_global_rect()
	var tr_r: Rect2 = ui._tray_right.get_global_rect()
	var act_l: Rect2 = ui._action_left.get_global_rect()
	var board_r: Rect2 = ui._board.get_global_rect()
	_assert(not _rects_overlap(av_l, tr_l, 2), "left avatar overlaps tray")
	_assert(not _rects_overlap(av_r, tr_r, 2), "right avatar overlaps tray")
	_assert(not _rects_overlap(tr_l, board_r, 2), "left tray overlaps board")
	_assert(not _rects_overlap(tr_r, board_r, 2), "right tray overlaps board")
	_assert(not _rects_overlap(av_l, board_r, 2), "left avatar overlaps board")
	_assert(not _rects_overlap(av_r, board_r, 2), "right avatar overlaps board")
	_assert(ui._skill_btn_left.alignment == HORIZONTAL_ALIGNMENT_CENTER, "left skill text not horizontally centered")
	_assert(ui._skill_btn_right.alignment == HORIZONTAL_ALIGNMENT_CENTER, "right skill text not horizontally centered")
	_assert(ui._skill_btn_left.get_theme_font_size("font_size") == MangqiClassicHudChrome.SZ_SKILL_FONT, "left skill font size not applied at 1600x900")
	_assert(ui._skill_btn_right.get_theme_font_size("font_size") == MangqiClassicHudChrome.SZ_SKILL_FONT, "right skill font size not applied at 1600x900")
	_assert(ui._skill_btn_left.get_theme_constant("outline_size") == MangqiClassicHudChrome.SZ_SKILL_OUTLINE, "left skill outline not applied")
	var sk_l: Vector2 = ui._skill_btn_left.get_global_rect().size
	var sk_r: Vector2 = ui._skill_btn_right.get_global_rect().size
	_assert(is_equal_approx(sk_l.x, MangqiClassicHudChrome.SZ_SKILL.x) and is_equal_approx(sk_l.y, MangqiClassicHudChrome.SZ_SKILL.y), "left skill size at 1600x900 got %s" % sk_l)
	_assert(is_equal_approx(sk_r.x, MangqiClassicHudChrome.SZ_SKILL.x) and is_equal_approx(sk_r.y, MangqiClassicHudChrome.SZ_SKILL.y), "right skill size at 1600x900 got %s" % sk_r)
	_assert(sk_l.x > 320.0 and sk_l.y < 138.0, "left skill not flatter/wider than v5 320x138 (got %s)" % sk_l)
	# Pair should be centered in the viewport.
	var pair_l: float = ui._skill_btn_left.get_global_rect().position.x
	var pair_r: float = ui._skill_btn_right.get_global_rect().end.x
	var pair_mid: float = (pair_l + pair_r) * 0.5
	_assert(abs(pair_mid - 800.0) <= 8.0, "skill pair not horizontally centered (mid=%s)" % pair_mid)
	if ui._action_left.visible:
		_assert(not _rects_overlap(act_l, tr_l, 2), "行動 overlaps left tray")
		# The board control includes a few pixels of empty padding above the
		# visible wood (~7px at 1600×900). Inset that padding so the check
		# is against the painted board, not the empty margin.
		var board_visual := board_r.grow_individual(-6.0, -8.0, -6.0, -6.0)
		_assert(not _rects_overlap(act_l, board_visual, 1), "行動 overlaps visible board (act=%s board=%s visual=%s)" % [act_l, board_r, board_visual])
	ui._open_options()
	await _wait(4)
	var opt_r: Rect2 = ui._options_panel.get_global_rect()
	_assert(not _rects_overlap(opt_r, r00, 1), "options overlaps cell 0,0")
	_assert(not _rects_overlap(opt_r, r03, 1), "options overlaps cell 0,3")
	_assert(not _rects_overlap(opt_r, r70, 1), "options overlaps cell 7,0")
	# A mid-board cell should stay clear
	var c33 = ui._board._cells[3][1]
	_assert(not _rects_overlap(opt_r, c33.get_global_rect(), 1), "options overlaps mid cell")
	ui._close_options()

	# 返回 emits request_home
	var home_asked := {"v": false}
	ui.request_home.connect(func() -> void: home_asked["v"] = true)
	ui._on_options_return()
	_assert(home_asked["v"] == true, "返回 did not emit request_home")
	_assert(not ui.is_options_open(), "options closed on 返回")

	# 提和 / 認輸 / 追遲 / 結算
	# Reset a clean match for resign/draw so we are not in a weird empty-board state.
	ui.configure_character(MangqiCornerCast.Id.AJI, -1)
	ui._start_new(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVAI)
	await _wait(4)
	ui._flash_warn_banner("警告 1/3")
	await _wait(1)
	_assert(ui._warn_bar.visible and ui._warn_label.text.find("警告") >= 0, "chase warn banner")
	ui._hide_warn_banner()

	# Force draw-offer condition
	ui.session.rules.draw_offer.non_capture_move_count = 40
	ui.session.rules.draw_offer.condition_met_count = 1
	_assert(ui.session.can_offer_draw(), "can offer draw after 40")
	ui._refresh()
	_assert(not ui._draw_btn.disabled, "求和 enabled at 40")
	ui._on_offer_draw()
	await _wait(2)
	_assert(ui._draw_dialog.visible, "draw dialog open")
	_assert(str(ui._draw_dialog_label.text).find("求和") >= 0, "draw dialog uses 求和")
	_assert(str(ui._draw_dialog_label.text).find("和棋") < 0, "draw dialog still says 和棋")
	ui._on_reject_draw()
	await _wait(1)
	_assert(not ui._draw_dialog.visible, "draw dialog closed")
	_assert(str(ui._status.text).find("求和") >= 0, "reject status 求和")

	ui._on_resign()
	await _wait(3)
	_assert(ui.session.is_finished(), "resign finished match")
	_assert(not ui._clock_running, "clock stopped at end")
	_assert(ui._overlay.visible, "end overlay shown")
	_assert(ui._overlay._rematch_btn != null and ui._overlay._rematch_btn.visible, "classic 新對局 on overlay")
	_assert(ui._overlay._rematch_btn.text == "新對局", "rematch label")
	_assert(ui._overlay._close_btn.visible and ui._overlay._close_btn.text == "關閉", "close still present")

	# Default path (other modes): rematch hidden
	var plain := MangqiEndOverlay.new()
	root.add_child(plain)
	await _wait(2)
	plain.show_result(MangqiEndOverlay.Kind.WIN, "測試", "")
	_assert(plain._rematch_btn != null and not plain._rematch_btn.visible, "default overlay has no 新對局")
	plain.queue_free()

	ui.queue_free()
	await _wait(4)

func _test_home_return() -> void:
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	root.add_child(home)
	await _wait(10)
	_assert(home._match_ui == null or not (home._match_host and home._match_host.visible), "home starts without match")
	home._open_match_configured(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVAI)
	await _wait(10)
	_assert(home._match_ui != null, "classic match opened")
	_assert(home._match_host.visible, "match host visible")
	_assert(not home._match_ui.has_meta("home_back_injected"), "classic must not inject 回主頁")
	# 返回 should go home
	home._match_ui._on_options_return()
	await _wait(6)
	_assert(home._home_root.visible, "home root visible after 返回")
	_assert(not home._match_host.visible, "match host hidden after 返回")
	home.queue_free()
	await _wait(2)
