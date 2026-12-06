## Regression for 2026-11-20: 行動紅黑、四人行動不出框、單人選角保留、技能核對。
extends SceneTree

const OK := "SMOKE_HUD_ACTION_SOLO_SKILL_20261120_OK"
const FAIL := "SMOKE_HUD_ACTION_SOLO_SKILL_20261120_FAIL"

var _dead: bool = false

func _fail(msg: String) -> void:
	if _dead:
		return
	_dead = true
	push_error(FAIL + ": " + msg)
	print(FAIL + ": " + msg)
	quit(1)

func _assert(cond: bool, msg: String) -> bool:
	if _dead:
		return false
	if not cond:
		_fail(msg)
		return false
	return true

func _init() -> void:
	call_deferred("_run")

func _wait(n: int = 4) -> void:
	for _i in n:
		await process_frame

func _run() -> void:
	MangqiArtTheme.ensure_ui_font()
	_test_action_textures()
	if _dead:
		return
	_test_solo_and_duo_casts()
	if _dead:
		return
	_test_classic_and_four_skills()
	if _dead:
		return
	await _test_four_badge_placement()
	if _dead:
		return
	await _test_solo_school_hud()
	if _dead:
		return
	await _test_classic_action_colors_ui()
	if _dead:
		return
	print(OK)
	quit(0)


func _test_action_textures() -> void:
	var neu: Texture2D = MangqiClassicHudChrome.action_circle_texture(128, -1)
	var red: Texture2D = MangqiClassicHudChrome.action_circle_texture(128, int(MangqiPiece.ColorSide.RED))
	var blk: Texture2D = MangqiClassicHudChrome.action_circle_texture(128, int(MangqiPiece.ColorSide.BLACK))
	_assert(neu != null and red != null and blk != null, "action textures must build")
	var rc: Color = red.get_image().get_pixel(64, 64)
	var bc: Color = blk.get_image().get_pixel(64, 64)
	var nc: Color = neu.get_image().get_pixel(64, 64)
	_assert(rc.r > 0.55 and rc.r > rc.g + 0.25 and rc.r > rc.b + 0.25, "red action fill not red, got %s" % rc)
	var b_luma: float = 0.2126 * bc.r + 0.7152 * bc.g + 0.0722 * bc.b
	_assert(b_luma < 0.28 and bc.r < 0.35 and bc.g < 0.35, "black action fill not black, got %s luma=%.3f" % [bc, b_luma])
	_assert(nc.b > 0.4 or (nc.g > 0.4 and nc.r < 0.5), "neutral action should stay the mid-tone candy, got %s" % nc)
	_assert(rc != bc and rc != nc and bc != nc, "red/black/neutral fills must differ")
	# Gold PNG is still on disk and unused for the live badge.
	_assert(FileAccess.file_exists(ProjectSettings.globalize_path(MangqiClassicHudChrome.BTN_ART_ACTION)), "must not delete Gemini-hud-btn-action.png")
	print("ACTION_CIRCLE_RED_BLACK_OK")


func _test_solo_and_duo_casts() -> void:
	var ui_script: Script = load("res://scripts/ui/four_main_ui.gd")
	var ui = ui_script.new()
	ui.empty_seats_are_ai = false
	ui.seat_usernames = ["", "", "", ""]
	var picked: int = MangqiCornerCast.Id.LETIAN
	var ids: Array = [picked]
	for i in 4:
		if i not in ids:
			ids.append(i)
		if ids.size() == 4:
			break
	ui._cast_ids = ids.duplicate()
	_assert(not ui._seat_is_ai_for_cast(0) and not ui._seat_is_ai_for_cast(2), "solo 0/2 human")
	_assert(ui._seat_is_ai_for_cast(1) and ui._seat_is_ai_for_cast(3), "solo 1/3 AI")
	ui._reroll_ai_cast_corners()
	_assert(int(ui._cast_ids[0]) == picked, "solo keep 席0")
	_assert(MangqiCornerCast.is_valid_id(int(ui._cast_ids[2])) and int(ui._cast_ids[2]) != picked, "solo 席2 unique")
	ui.empty_seats_are_ai = true
	ui.seat_usernames = ["玩家一", "", "玩家二", ""]
	ui._cast_ids = [MangqiCornerCast.Id.JINJIN, MangqiCornerCast.Id.LETIAN, MangqiCornerCast.Id.AJI, MangqiCornerCast.Id.LONGGE]
	ui._reroll_ai_cast_corners()
	_assert(int(ui._cast_ids[0]) == MangqiCornerCast.Id.JINJIN and int(ui._cast_ids[2]) == MangqiCornerCast.Id.AJI, "coop casts kept")
	ui.seat_usernames = ["玩家一", "", "", "玩家二"]
	ui._cast_ids = [MangqiCornerCast.Id.JINJIN, MangqiCornerCast.Id.LETIAN, MangqiCornerCast.Id.AJI, MangqiCornerCast.Id.LONGGE]
	ui._reroll_ai_cast_corners()
	_assert(int(ui._cast_ids[0]) == MangqiCornerCast.Id.JINJIN and int(ui._cast_ids[3]) == MangqiCornerCast.Id.LONGGE, "versus casts kept")
	ui.free()
	print("SOLO_AND_DUO_CAST_OK")


func _hidden_chariot(color: int, revealed: bool = false) -> MangqiPiece:
	return MangqiPiece.new(MangqiPiece.Type.CHARIOT, color, revealed)


func _test_classic_and_four_skills() -> void:
	_assert(MangqiClassicHudChrome.classic_skill_label(MangqiCornerCast.Id.JINJIN) == "棋力", "棋力 label")
	_assert(MangqiClassicHudChrome.classic_skill_label(MangqiCornerCast.Id.AJI) == "窺車", "窺車 no count")
	_assert(MangqiClassicHudChrome.classic_skill_label(MangqiCornerCast.Id.LETIAN) == "強運", "強運 label")
	_assert(MangqiClassicHudChrome.classic_skill_label(MangqiCornerCast.Id.LONGGE) == "回棋（每局 1）", "回棋 label")
	_assert(not MangqiClassicHudChrome.skill_is_usable(MangqiCornerCast.Id.JINJIN), "棋力 is passive")
	_assert(not MangqiClassicHudChrome.skill_is_usable(MangqiCornerCast.Id.LETIAN), "強運 is passive")
	_assert(MangqiClassicHudChrome.skill_is_usable(MangqiCornerCast.Id.AJI), "窺車 active")
	_assert(MangqiClassicHudChrome.skill_is_usable(MangqiCornerCast.Id.LONGGE), "回棋 active")

	# Classic 窺車
	var cs := MangqiMatchSession.new()
	cs.set_character(MangqiCornerCast.Id.AJI)
	cs.start_match(MangqiMatchSession.AiLevel.GEMINI, MangqiMatchSession.Mode.PVAI)
	var board: MangqiBoard = cs.rules.board
	board.clear()
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	board.set_piece(3, 2, _hidden_chariot(MangqiPiece.ColorSide.BLACK))
	board.set_piece(1, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	board.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	cs.rules.colors_assigned = true
	cs.human_color = MangqiPiece.ColorSide.RED
	cs.ai_color = MangqiPiece.ColorSide.BLACK
	cs.rules.side_to_move = MangqiPiece.ColorSide.RED
	var peek: Dictionary = cs.skills.try_peek_hidden_chariot(board)
	_assert(bool(peek.get("ok", false)), "classic 窺車 should find hidden chariot: %s" % peek)
	_assert(cs.skills.peek_uses_left == 0, "classic 窺車 consumes the one use")
	var again: Dictionary = cs.skills.try_peek_hidden_chariot(board)
	_assert(not bool(again.get("ok", false)), "classic 窺車 used up must fail")

	# Classic 回棋：對齊 smoke_undo_pair 的合法走／吃設定，走一步非翻再撤回。
	var us := MangqiMatchSession.new()
	us.set_character(MangqiCornerCast.Id.LONGGE)
	us.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	var ub: MangqiBoard = us.rules.board
	ub.clear()
	us.rules.colors_assigned = true
	us.rules.first_mover_color = MangqiPiece.ColorSide.RED
	us.rules.side_to_move = MangqiPiece.ColorSide.RED
	us.rules.plies_played = 4
	us.human_color = MangqiPiece.ColorSide.RED
	us.ai_color = MangqiPiece.ColorSide.BLACK
	ub.set_piece(0, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	ub.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	ub.set_piece(7, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var moved_ok: bool = us.try_player_move(MangqiMove.new(0, 2, 0, 1))
	_assert(moved_ok and ub.get_piece(0, 1) != null, "classic setup move for 回棋")
	if _dead:
		return
	var undo: Dictionary = us.skills.try_undo_one_ply(us)
	print("CLASSIC_UNDO ", undo)
	_assert(bool(undo.get("ok", false)), "classic 回棋 result: %s" % undo)
	if _dead:
		return
	_assert(us.skills.undo_uses_left == 0, "classic 回棋 consumes the one use")
	var ub2: MangqiBoard = us.rules.board
	_assert(ub2.get_piece(0, 2) != null, "classic 回棋 restores the piece")
	_assert(ub2.get_piece(0, 1) == null, "classic 回棋 clears the destination")

	# Classic / four 強運 passive
	var rt := MangqiCornerCastRuntime.new()
	rt.reset_for_match(MangqiCornerCast.Id.LETIAN)
	var lb := MangqiBoard.new()
	lb.clear()
	# Enemy major at (2,2), hidden own piece beside it at (2,1), and a friendly major hidden elsewhere.
	lb.set_piece(2, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	lb.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	lb.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	_assert(rt.flip_weight_bias_for_cell(lb, 2, 1, MangqiPiece.ColorSide.RED) > 1.0, "強運 weights a hot cell")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var weighted := false
	for s in 40:
		rng.seed = s
		var clone: MangqiBoard = lb.duplicate() if lb.has_method("duplicate") else null
		# Manual clone if needed
		if clone == null:
			clone = MangqiBoard.new()
			clone.clear()
			for x in MangqiBoard.WIDTH:
				for y in MangqiBoard.HEIGHT:
					var src: MangqiPiece = lb.get_piece(x, y)
					if src:
						clone.set_piece(x, y, MangqiPiece.new(src.type, src.color, src.is_revealed))
		if rt.apply_major_flip_bias(clone, 2, 1, int(MangqiPiece.ColorSide.RED), rng):
			weighted = true
			break
	_assert(weighted, "強運 apply_major_flip_bias should run on a hot cell")

	# 棋力 is the baseline character: no active skill, no coded passive (PHASE2).
	var jq := MangqiCornerCastRuntime.new()
	jq.reset_for_match(MangqiCornerCast.Id.JINJIN)
	_assert(not jq.has_active_skill(), "棋力 must not become an active skill")
	_assert(jq.flip_weight_bias_for_cell(lb, 2, 1, MangqiPiece.ColorSide.RED) == 1.0, "棋力 must not steal 強運 bias")

	# Four 窺車 + 回棋 via session
	var fs := MangqiFourMatchSession.new()
	_assert(fs.set_four_cast([
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.LONGGE,
		MangqiCornerCast.Id.LETIAN,
	]), "four set casts")
	fs.start_match(MangqiFourMatchSession.AiLevel.EASY, MangqiFourMatchSession.Mode.PVAI)
	fs.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	var fb: MangqiBoard = fs.rules.board
	fb.clear()
	fb.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	fb.set_piece(5, 1, _hidden_chariot(MangqiPiece.ColorSide.BLACK))
	fb.set_piece(2, 2, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	fb.set_piece(7, 2, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	fs.rules.colors_assigned = true
	fs.rules.player_color = MangqiPiece.ColorSide.RED
	fs.rules.opponent_color = MangqiPiece.ColorSide.BLACK
	var fp: Dictionary = fs.try_active_peek()
	_assert(bool(fp.get("ok", false)), "four 窺車 should work: %s" % fp)
	_assert(fs.runtime_player_left().peek_uses_left == 0, "four 窺車 consumes use")

	# Four 回棋：人類席 2（阿隆哥）在右半走一步非翻再撤回。
	fs.rules.phase = MangqiFourMatchRules.Phase.PLAYER_RIGHT
	fs.rules.plies_played = 4
	fb.set_piece(6, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	var play_ok: bool = fs.try_player_move(MangqiMove.new(6, 2, 6, 1))
	print("FOUR_UNDO_SETUP_MOVE ", play_ok, " dest=", fs.rules.board.get_piece(6, 1) != null)
	_assert(play_ok, "four setup move for 回棋")
	if _dead:
		return
	var fu: Dictionary = fs.try_active_undo()
	print("FOUR_UNDO_TRY ", fu)
	_assert(bool(fu.get("ok", false)), "four 回棋 should succeed after a non-flip move: %s" % fu)
	if _dead:
		return
	_assert(fs.runtime_player_right().undo_uses_left == 0, "four 回棋 consumes use")
	_assert(fs.rules.board.get_piece(6, 2) != null, "four 回棋 restores the piece")
	_assert(fs.rules.board.get_piece(6, 1) == null, "four 回棋 clears the destination")
	print("SKILLS_CLASSIC_AND_FOUR_OK")


func _size_window(vp: Vector2i) -> Window:
	var root := get_root()
	var win := root as Window
	if win:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		win.content_scale_size = Vector2i(0, 0)
		win.size = vp
	root.size = vp
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(vp)
	return win


func _test_four_badge_placement() -> void:
	for vp in [Vector2i(1280, 800), Vector2i(1600, 900)]:
		_size_window(vp)
		var ui_script: Script = load("res://scripts/ui/four_main_ui.gd")
		var ui: Control = ui_script.new()
		ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		get_root().add_child(ui)
		ui.size = Vector2(vp)
		ui.configure_empty_seats_are_ai(false)
		ui.configure_seats(["", "", "", ""])
		ui.start_configured_match(
			MangqiFourMatchSession.AiLevel.EASY,
			MangqiFourMatchSession.Mode.PVAI,
			"",
			[MangqiCornerCast.Id.JINJIN, MangqiCornerCast.Id.AJI, MangqiCornerCast.Id.LETIAN, MangqiCornerCast.Id.LONGGE]
		)
		if ui._ai_timer:
			ui._ai_timer.stop()
		# Assign colours so red/black textures apply.
		ui.session.rules.colors_assigned = true
		ui.session.rules.player_color = MangqiPiece.ColorSide.RED
		ui.session.rules.opponent_color = MangqiPiece.ColorSide.BLACK
		await _wait(10)
		ui._style_action_badges()
		# Show every badge to measure the acting-seat placement for all four.
		for seat in 4:
			ui.session.rules.phase = seat
			ui._refresh_action_badges()
			await _wait(3)
			var badge: Control = ui._action_badges[seat]
			_assert(badge != null and badge.visible, "seat %d badge visible at %s" % [seat, vp])
			var br: Rect2 = badge.get_global_rect()
			var view := Rect2(ui.global_position, ui.size)
			_assert(br.position.x >= view.position.x - 0.5, "seat %d x0 out at %s (%s vs %s)" % [seat, vp, br, view])
			_assert(br.position.y >= view.position.y - 0.5, "seat %d y0 out at %s" % [seat, vp])
			_assert(br.end.x <= view.end.x + 0.5, "seat %d x1 out at %s (%s vs %s)" % [seat, vp, br, view])
			_assert(br.end.y <= view.end.y + 0.5, "seat %d y1 out at %s" % [seat, vp])
			var board_r: Rect2 = ui._board.get_global_rect()
			var overlap := br.intersection(board_r)
			_assert(overlap.size.x * overlap.size.y < 8.0, "seat %d badge covers board at %s overlap=%s" % [seat, vp, overlap])
			var lab := badge.get_node_or_null("label") as Label
			_assert(lab != null and lab.visible and lab.text == "行動", "seat %d 「行動」visible" % seat)
			var col: int = ui._seat_piece_color(seat)
			_assert(col == (int(MangqiPiece.ColorSide.RED) if seat == 0 or seat == 2 else int(MangqiPiece.ColorSide.BLACK)), "seat %d color" % seat)
		# Restore phase 0 and hide extras
		ui.session.rules.phase = 0
		ui._refresh_action_badges()
		get_root().remove_child(ui)
		ui.free()
		print("FOUR_ACTION_IN_FRAME_OK size=%s" % vp)


func _test_solo_school_hud() -> void:
	_size_window(Vector2i(1600, 900))
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(home)
	home.size = Vector2(1600, 900)
	await _wait(8)
	var picked: int = MangqiCornerCast.Id.AJI
	home.start_school_flow_match(1, false, 1, picked, -1, -1)
	await _wait(12)
	var ui = home._four_match_ui
	_assert(ui != null, "school solo four must open four HUD")
	if ui == null:
		return
	var casts := []
	for cid in ui._cast_ids:
		casts.append(MangqiCornerCast.display_name(int(cid)))
	_assert(int(ui._cast_ids[0]) == picked, "school solo 席0 keeps 阿雞, got %s" % str(casts))
	if _dead:
		return
	_assert(MangqiCornerCast.is_valid_id(int(ui._cast_ids[2])) and int(ui._cast_ids[2]) != picked, "school solo 席2 unique")
	_assert(str(ui._seat_names[0].text) == "阿雞", "HUD 席0 name 阿雞, got %s" % str(ui._seat_names[0].text))
	_assert(str(ui._seat_names[2].text) != "—" and str(ui._seat_names[2].text) != "", "HUD 席2 name visible, got %s" % str(ui._seat_names[2].text))
	_assert(ui._seat_busts[0].texture != null, "HUD 席0 bust not empty")
	_assert(ui._seat_busts[2].texture != null, "HUD 席2 bust not empty")
	_assert(ui.empty_seats_are_ai == false, "solo empty_seats_are_ai stays false")
	_assert(ui.seat_usernames.size() == 4 and str(ui.seat_usernames[1]) == "" and str(ui.seat_usernames[3]) == "", "solo seats stay empty names, got %s" % str(ui.seat_usernames))
	if ui._ai_timer:
		ui._ai_timer.stop()
	get_root().remove_child(home)
	home.free()
	print("SOLO_SCHOOL_FOUR_HUD_CAST_OK")


func _test_classic_action_colors_ui() -> void:
	_size_window(Vector2i(1600, 900))
	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(ui)
	ui.size = Vector2(1600, 900)
	await _wait(8)
	if ui.has_method("configure_character"):
		ui.configure_character(MangqiCornerCast.Id.JINJIN, -1)
	await _wait(4)
	var left_lab: Label = ui._action_left_label
	_assert(left_lab != null and left_lab.visible and left_lab.text == "行動", "classic 行動 label visible before 分色")
	# After 分色: left red, right black
	if ui.session:
		ui.session.rules.colors_assigned = true
		if ui.session.mode == MangqiMatchSession.Mode.PVAI:
			ui.session.human_color = MangqiPiece.ColorSide.RED
			ui.session.ai_color = MangqiPiece.ColorSide.BLACK
		ui._style_action_badges()
		ui._refresh_seat_chrome()
		await _wait(4)
	_assert(ui._action_color_for_side(true) == int(MangqiPiece.ColorSide.RED), "classic left red")
	_assert(ui._action_color_for_side(false) == int(MangqiPiece.ColorSide.BLACK), "classic right black")
	if ui._action_left_label:
		_assert(ui._action_left_label.visible and ui._action_left_label.text == "行動", "classic 行動 still visible after 分色")
	get_root().remove_child(ui)
	ui.free()
	print("CLASSIC_ACTION_COLORS_UI_OK")
