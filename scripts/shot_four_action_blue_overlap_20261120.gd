## Visual evidence 2026-11-20: four first-move blue 行動鍵 (unforced 分色)
## and badges that sit beside the bust without covering the face or ring.
## Writes only into Docs/screenshots/four_action_blue_overlap_20261120/.
extends SceneTree

const OUT_REL := "res://Docs/screenshots/four_action_blue_overlap_20261120"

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
	await _wait(10)
	var abs_out := ProjectSettings.globalize_path(OUT_REL)
	DirAccess.make_dir_recursive_absolute(abs_out)
	var path := abs_out.path_join(name)
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", name, " ", img.get_width(), "x", img.get_height())

func _run() -> void:
	MangqiArtTheme.ensure_ui_font()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REL))

	# 1) Real school openings — never force colors_assigned.
	for vp in [Vector2i(1600, 900), Vector2i(1280, 800)]:
		_resize(vp)
		await _school_opening("solo", false, -1, MangqiCornerCast.Id.AJI, -1, vp)
		await _school_opening("coop", true, 0, MangqiCornerCast.Id.JINJIN, MangqiCornerCast.Id.AJI, vp)
		await _school_opening("versus", true, 1, MangqiCornerCast.Id.JINJIN, MangqiCornerCast.Id.LONGGE, vp)

	# 2) After a real first flip: red/black badges, all four acting seats, both sizes.
	#    Filenames mark 首翻之後 so they cannot be mistaken for the opening.
	for vp in [Vector2i(1600, 900), Vector2i(1280, 800)]:
		_resize(vp)
		await _after_flip_seats(vp)

	print("SHOT_FOUR_ACTION_BLUE_OVERLAP_20261120_OK")
	quit(0)

func _tag(vp: Vector2i) -> String:
	return "%dx%d" % [vp.x, vp.y]

func _school_opening(mode: String, duo: bool, pairing: int, id_a: int, id_b: int, vp: Vector2i) -> void:
	await _clear()
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home.size = Vector2(vp)
	root.add_child(home)
	home.start_school_flow_match(1, duo, 1, id_a, id_b, pairing)
	await _wait(12)
	var ui = home._four_match_ui
	if ui == null:
		push_error("SHOT_FAIL no four HUD for " + mode)
		return
	if ui._ai_timer:
		ui._ai_timer.stop()
	if ui._status:
		ui._status.text = ""
	print("OPENING mode=", mode, " size=", _tag(vp), " colors_assigned=", ui.session.colors_assigned(), " seat0_color=", ui._seat_piece_color(0))
	ui._style_action_badges()
	ui._refresh_action_badges()
	ui._place_action_badges()
	await _save("01_%s_opening_blue_%s.png" % [mode, _tag(vp)])

func _after_flip_seats(vp: Vector2i) -> void:
	await _clear()
	var ui_script: Script = load("res://scripts/ui/four_main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size = Vector2(vp)
	root.add_child(ui)
	ui.configure_empty_seats_are_ai(false)
	ui.configure_seats(["", "", "", ""])
	ui.start_configured_match(
		MangqiFourMatchSession.AiLevel.EASY,
		MangqiFourMatchSession.Mode.PVAI,
		"",
		[
			MangqiCornerCast.Id.JINJIN,
			MangqiCornerCast.Id.AJI,
			MangqiCornerCast.Id.LETIAN,
			MangqiCornerCast.Id.LONGGE,
		]
	)
	if ui._ai_timer:
		ui._ai_timer.stop()
	await _wait(10)
	# Unforced opening at this size (configured start, not school) — extra evidence.
	if ui._status:
		ui._status.text = ""
	print("CONFIG_OPENING size=", _tag(vp), " colors_assigned=", ui.session.colors_assigned())
	ui._style_action_badges()
	ui._refresh_action_badges()
	ui._place_action_badges()
	await _save("02_configured_opening_blue_%s.png" % _tag(vp))

	# Real first flip (same path as play), then photograph each acting seat.
	ui.session.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	var flipped := _flip_first_hidden(ui)
	await _wait(6)
	print("AFTER_FLIP size=", _tag(vp), " ok=", flipped, " assigned=", ui.session.colors_assigned(), " player=", ui.session.rules.player_color, " opp=", ui.session.rules.opponent_color)
	if ui._status:
		ui._status.text = ""
	for seat in 4:
		ui.session.rules.phase = seat
		ui._style_action_badges()
		ui._refresh_action_badges()
		ui._place_action_badges()
		ui._refresh_busts()
		await _wait(4)
		await _save("03_after_first_flip_seat%d_acting_%s.png" % [seat, _tag(vp)])

func _flip_first_hidden(ui: Control) -> bool:
	if ui == null or ui.session == null:
		return false
	var board: MangqiBoard = ui.session.rules.board
	for x in 4:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or p.is_revealed:
				continue
			var ok: bool = ui.session.try_player_move(MangqiMove.new(x, y, x, y, true, false))
			print("FLIP_AT ", x, ",", y, " ok=", ok)
			return ok
	return false
