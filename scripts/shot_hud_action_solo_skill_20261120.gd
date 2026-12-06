## Visual evidence for 2026-11-20 HUD 行動紅黑、四人不出框、單人選角、技能.
## Writes into Docs/screenshots/hud_action_solo_skill_20261120/ only.
extends SceneTree

const OUT_REL := "res://Docs/screenshots/hud_action_solo_skill_20261120"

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
	var abs_out := ProjectSettings.globalize_path(OUT_REL)
	DirAccess.make_dir_recursive_absolute(abs_out)

	# --- Classic action: pre-color, then red, then black ---
	_resize(Vector2i(1600, 900))
	await _classic_action_shots()
	await _classic_skill_shots()

	# --- Four action at both sizes ---
	for vp in [Vector2i(1600, 900), Vector2i(1280, 800)]:
		_resize(vp)
		await _four_action_shots(vp)

	# --- Solo school HUD ---
	_resize(Vector2i(1600, 900))
	await _solo_school_shot()

	# --- Four skill labels + peek ---
	_resize(Vector2i(1600, 900))
	await _four_skill_shots()

	print("SHOT_HUD_ACTION_SOLO_SKILL_20261120_OK")
	quit(0)

func _make_classic(left_id: int, right_id: int = -1, pvp: bool = false) -> Control:
	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size = Vector2(1600, 900)
	root.add_child(ui)
	return ui

func _classic_action_shots() -> void:
	await _clear()
	var ui: Control = _make_classic(MangqiCornerCast.Id.JINJIN)
	await _wait(10)
	ui.configure_character(MangqiCornerCast.Id.JINJIN, -1)
	if ui.has_method("start_configured_match"):
		ui.start_configured_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI, "")
	elif ui.has_method("_start_new"):
		ui._start_new(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	if ui._ai_timer:
		ui._ai_timer.stop()
	await _wait(8)
	ui._status.text = ""
	ui._style_action_badges()
	ui._refresh_seat_chrome()
	await _save("01_classic_action_neutral.png")

	# 分色：左紅右黑，輪到左
	ui.session.rules.colors_assigned = true
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.first_mover_color = MangqiPiece.ColorSide.RED
	ui.session.rules.side_to_move = MangqiPiece.ColorSide.RED
	ui._style_action_badges()
	ui._refresh_seat_chrome()
	if ui._action_left:
		ui._action_left.visible = true
	if ui._action_right:
		ui._action_right.visible = false
	await _save("02_classic_action_red.png")

	# 輪到右（黑）
	ui.session.rules.side_to_move = MangqiPiece.ColorSide.BLACK
	ui._style_action_badges()
	ui._refresh_seat_chrome()
	if ui._action_left:
		ui._action_left.visible = false
	if ui._action_right:
		ui._action_right.visible = true
	ui._place_action_badges()
	await _save("03_classic_action_black.png")

func _classic_skill_shots() -> void:
	# 棋力（被動，不可按）vs 窺車（主動），再拍窺車標出暗車。
	await _clear()
	var ui: Control = _make_classic(MangqiCornerCast.Id.JINJIN)
	await _wait(10)
	ui.player_b_username = "對手"
	ui.configure_character(MangqiCornerCast.Id.JINJIN, MangqiCornerCast.Id.AJI)
	ui._start_new(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVP)
	if ui._ai_timer:
		ui._ai_timer.stop()
	await _wait(8)
	ui._status.text = ""
	await _save("13_classic_skills_qili_peek_labels.png")

	# Force a hidden chariot and peek.
	var board: MangqiBoard = ui.session.rules.board
	board.clear()
	board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	board.set_piece(3, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, false))
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	ui.session.rules.colors_assigned = true
	ui.session.rules.first_mover_color = MangqiPiece.ColorSide.RED
	ui.session.rules.side_to_move = MangqiPiece.ColorSide.RED
	# Peek belongs to 阿雞 on the right in this PVP pairing; use skills_b if that's AJI.
	var rt: MangqiCornerCastRuntime = ui.session.skills_b
	if rt == null or rt.character_id != MangqiCornerCast.Id.AJI:
		rt = ui.session.skills
	var peek: Dictionary = rt.try_peek_hidden_chariot(board)
	print("SHOT_CLASSIC_PEEK ", peek)
	ui._refresh()
	ui._status.text = str(peek.get("message", "窺車"))
	await _save("14_classic_skill_peek_mark.png")

	await _clear()
	var ui2: Control = _make_classic(MangqiCornerCast.Id.LETIAN)
	await _wait(10)
	ui2.player_b_username = "對手"
	ui2.configure_character(MangqiCornerCast.Id.LETIAN, MangqiCornerCast.Id.LONGGE)
	ui2._start_new(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVP)
	if ui2._ai_timer:
		ui2._ai_timer.stop()
	await _wait(8)
	ui2._status.text = ""
	await _save("15_classic_skills_lucky_undo_labels.png")

func _make_four(vp: Vector2i, casts: Array) -> Control:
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
		casts
	)
	if ui._ai_timer:
		ui._ai_timer.stop()
	ui.session.rules.colors_assigned = true
	ui.session.rules.player_color = MangqiPiece.ColorSide.RED
	ui.session.rules.opponent_color = MangqiPiece.ColorSide.BLACK
	return ui

func _four_action_shots(vp: Vector2i) -> void:
	var tag := "%dx%d" % [vp.x, vp.y]
	var casts := [MangqiCornerCast.Id.JINJIN, MangqiCornerCast.Id.AJI, MangqiCornerCast.Id.LETIAN, MangqiCornerCast.Id.LONGGE]
	for seat in 4:
		await _clear()
		var ui: Control = _make_four(vp, casts)
		await _wait(10)
		ui.session.rules.phase = seat
		if ui._ai_timer:
			ui._ai_timer.stop()
		ui._status.text = ""
		ui._refresh_action_badges()
		ui._refresh()
		# Keep only the acting badge visible after refresh.
		await _save("four_action_seat%d_%s.png" % [seat, tag])

func _solo_school_shot() -> void:
	await _clear()
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home.size = Vector2(1600, 900)
	root.add_child(home)
	await _wait(8)
	home.start_school_flow_match(1, false, 1, MangqiCornerCast.Id.AJI, -1, -1)
	await _wait(12)
	var ui = home._four_match_ui
	if ui and ui._ai_timer:
		ui._ai_timer.stop()
	if ui:
		ui._status.text = ""
		ui._refresh()
	await _save("12_four_solo_selected_aji.png")

func _four_skill_shots() -> void:
	await _clear()
	var casts := [MangqiCornerCast.Id.AJI, MangqiCornerCast.Id.JINJIN, MangqiCornerCast.Id.LONGGE, MangqiCornerCast.Id.LETIAN]
	var ui: Control = _make_four(Vector2i(1600, 900), casts)
	await _wait(10)
	ui.session.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	if ui._ai_timer:
		ui._ai_timer.stop()
	ui._status.text = ""
	ui._refresh()
	await _save("16_four_skills_peek_qili.png")

	# Peek mark
	var board: MangqiBoard = ui.session.rules.board
	board.clear()
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, false))
	board.set_piece(2, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var peek: Dictionary = ui.session.try_active_peek()
	print("SHOT_FOUR_PEEK ", peek)
	ui._refresh()
	ui._status.text = str(peek.get("message", "窺車"))
	await _save("17_four_skill_peek_mark.png")

	# 強運 / 回棋 labels on the two human seats
	await _clear()
	var ui2: Control = _make_four(Vector2i(1600, 900), [
		MangqiCornerCast.Id.LETIAN,
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.LONGGE,
		MangqiCornerCast.Id.JINJIN,
	])
	await _wait(10)
	ui2.session.rules.phase = MangqiFourMatchRules.Phase.PLAYER_RIGHT
	if ui2._ai_timer:
		ui2._ai_timer.stop()
	ui2._status.text = ""
	ui2._refresh()
	await _save("18_four_skills_lucky_undo.png")
