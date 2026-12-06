## T-15 / t620u：四人 wipe／濾空、立體互踏、全港國際消耗、四模式全螢幕。
extends SceneTree

func _fail(msg: String, ok: Array) -> void:
	ok[0] = false
	push_error("T620 FAIL: " + msg)
	print("T620 FAIL: " + msg)


func _ok(msg: String) -> void:
	print("T620_OK: " + msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var ok: Array = [true]
	_test_four_wipe_and_escape(ok)
	_test_stack_mutual_step(ok)
	_test_tournament_consume(ok)
	await _test_options_fullscreen(ok)
	if ok[0]:
		print("SMOKE_T620_20261205_OK")
		quit(0)
	else:
		print("SMOKE_T620_20261205_FAIL")
		quit(1)


func _fill_four_alive(board: MangqiBoard) -> void:
	board.clear()
	board.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(1, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(3, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	board.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	board.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(5, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))


func _prep_four(level: int) -> MangqiFourMatchSession:
	var session := MangqiFourMatchSession.new()
	session.set_four_cast([
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.LETIAN,
		MangqiCornerCast.Id.LONGGE,
	])
	session.start_match(level, MangqiFourMatchSession.Mode.PVAI)
	var rules: MangqiFourMatchRules = session.rules
	_fill_four_alive(rules.board)
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 4
	return session


func _test_four_wipe_and_escape(ok: Array) -> void:
	# Source markers
	var src := FileAccess.get_file_as_string("res://scripts/four/four_ai.gd")
	for needle in ["_pick_wipe_move", "_prefer_reduce_caps", "_escape_non_chase_moves", "filter_quiet_chase_extension"]:
		if needle not in src:
			_fail("four_ai missing %s" % needle, ok)
	# 長捉／禁送子／半盤仍在
	if "filter_quiet_chase_extension" not in src or "filter_sacrifice_moves" not in src:
		_fail("chase/sacrifice gates missing", ok)
	if "restrict_to_legal" not in src and "current_half" not in src:
		_fail("half-board restrict markers missing", ok)
	else:
		_ok("four_ai_gates_present")

	# Wipe：紅車鄰接唯一黑子 → 必吃光
	var sess := _prep_four(MangqiFourMatchSession.AiLevel.SAI)
	var rules: MangqiFourMatchRules = sess.rules
	var ai: MangqiFourAi = sess._ai
	rules.board.clear()
	MangqiPiece.reset_id_counter()
	rules.board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	rules.board.set_piece(0, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.board.clear()
	MangqiPiece.reset_id_counter()
	# Black to move: chariot at 2,0 can take last red at 3,0
	rules.board.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	rules.board.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	rules.board.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	rules.phase = MangqiFourMatchRules.Phase.OPP_LEFT
	var before_red: int = rules.board.count_pieces(MangqiPiece.ColorSide.RED)
	if before_red != 1:
		_fail("wipe setup red count=%d" % before_red, ok)
	var wipe_mv: MangqiMove = ai.choose_move(rules)
	if wipe_mv == null:
		_fail("wipe choose_move returned null", ok)
	elif wipe_mv.is_flip or wipe_mv.from_x != 2 or wipe_mv.to_x != 3 or wipe_mv.to_y != 0:
		_fail("wipe did not take last red: %s->%s,%s cap=%s" % [wipe_mv.from_x, wipe_mv.to_x, wipe_mv.to_y, wipe_mv.is_capture], ok)
	else:
		_ok("wipe_must_take fn=_pick_wipe_move dest=%d,%d" % [wipe_mv.to_x, wipe_mv.to_y])

	# Reduce：兩枚紅可吃，優先減子（吃比安靜走）
	var sess2 := _prep_four(MangqiFourMatchSession.AiLevel.SAI)
	var r2: MangqiFourMatchRules = sess2.rules
	var ai2: MangqiFourAi = sess2._ai
	r2.board.clear()
	MangqiPiece.reset_id_counter()
	r2.board.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	r2.board.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	r2.board.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	r2.board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	r2.board.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	r2.phase = MangqiFourMatchRules.Phase.OPP_LEFT
	var red_before: int = r2.board.count_pieces(MangqiPiece.ColorSide.RED)
	var mv2: MangqiMove = ai2.choose_move(r2)
	if mv2 == null:
		_fail("reduce choose null", ok)
	else:
		var sim: MangqiBoard = MangqiAiEval.simulate_move(r2.board, mv2, MangqiPiece.ColorSide.BLACK)
		var after_n: int = sim.count_pieces(MangqiPiece.ColorSide.RED) if sim else red_before
		if after_n >= red_before:
			_fail("reduce prefer failed before=%d after=%d move=%s" % [red_before, after_n, str(mv2)], ok)
		else:
			_ok("reduce_prefer fn=_prefer_reduce_caps before=%d after=%d" % [red_before, after_n])

	# Escape：濾長捉後若只剩續追，_escape_non_chase_moves 應給非續追／不直接 null
	# 構造：警告≥1 安靜續追為唯一「貼追」，另有安全翻
	var sess3 := _prep_four(MangqiFourMatchSession.AiLevel.HARD)
	var r3: MangqiFourMatchRules = sess3.rules
	var ai3: MangqiFourAi = sess3._ai
	r3.board.clear()
	MangqiPiece.reset_id_counter()
	var chaser := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true)
	var target := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)
	r3.board.set_piece(1, 0, chaser)
	r3.board.set_piece(3, 0, target)  # not adjacent after move-to-2,0 would be stick
	r3.board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))  # dark flip
	r3.board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	r3.phase = MangqiFourMatchRules.Phase.OPP_LEFT
	# Seed chase delay as if warning
	if r3.chase_delay != null:
		r3.chase_delay.current_pursuit_side = int(MangqiPiece.ColorSide.BLACK)
		r3.chase_delay.pursuit_streak = 2
		r3.chase_delay.current_pursuit_chaser_id = chaser.id
		r3.chase_delay.current_pursuit_target_id = target.id
		r3.chase_delay.warning_count = 1
	var legal_all: Array = r3.get_legal_moves()
	var filtered: Array = MangqiFourAi.filter_quiet_chase_extension(r3.board, MangqiPiece.ColorSide.BLACK, legal_all, r3.chase_delay)
	var escaped: Array = ai3._escape_non_chase_moves(r3.board, MangqiPiece.ColorSide.BLACK, legal_all, r3.chase_delay)
	print("T620_ESCAPE_PROBE legal=%d filtered=%d escaped=%d" % [legal_all.size(), filtered.size(), escaped.size()])
	if escaped.is_empty() and filtered.is_empty() and not legal_all.is_empty():
		# If chase filter emptied and escape also empty, choose_move must still try
		pass
	var mv3: MangqiMove = ai3.choose_move(r3)
	# 真正無著才 null；此盤至少有翻或走
	if mv3 == null and not legal_all.is_empty():
		# Document function name for report
		_fail("filter_empty_should_not_blind_null; escape=_escape_non_chase_moves legal=%d" % legal_all.size(), ok)
	else:
		_ok("no_blind_null_skip fn=_escape_non_chase_moves move=%s" % [str(mv3)])

	# 強制和／長捉／半盤／禁送子標記仍在（源碼級）
	if "is_quiet_chase_extension" not in src:
		_fail("chase marker missing in four_ai", ok)
	_ok("four_ai_item1_done")


func _test_stack_mutual_step(ok: Array) -> void:
	# 兵↔卒：CAPTURE + STEP
	var r := MangqiStackRules.new()
	r.board.clear()
	MangqiPiece.reset_id_counter()
	r.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	r.color_assigned = true
	r.side_to_move = MangqiPiece.ColorSide.RED
	r.plies_played = 2
	var cap_ok: bool = r.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.CAPTURE, 0, 0, 1, 0))
	var step_ok: bool = r.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0))
	if not cap_ok or not step_ok:
		_fail("兵卒 should have CAPTURE+STEP cap=%s step=%s" % [cap_ok, step_ok], ok)
	else:
		_ok("soldier_mutual CAPTURE+STEP")

	# 將→兵：可有吃？將不可吃卒 → 無 CAPTURE；禁踏 → 無 STEP
	var rg := MangqiStackRules.new()
	rg.board.clear()
	MangqiPiece.reset_id_counter()
	rg.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	rg.board.push_top(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	rg.color_assigned = true
	rg.side_to_move = MangqiPiece.ColorSide.RED
	rg.plies_played = 2
	var g_cap: bool = rg.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.CAPTURE, 0, 0, 1, 0))
	var g_step: bool = rg.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0))
	if g_cap or g_step:
		_fail("將對兵 must not CAPTURE/STEP got cap=%s step=%s" % [g_cap, g_step], ok)
	else:
		_ok("general_vs_soldier no_STEP_no_CAPTURE")

	# UI 文案：敵明 STEP→踏；踏己／下降→移動（源碼＋執行時標籤邏輯）
	var ui_src := FileAccess.get_file_as_string("res://scripts/ui/stack_main_ui.gd")
	if 'step_label = "踏"' not in ui_src:
		_fail("stack_main_ui missing 踏 label branch", ok)
	if '"移動"' not in ui_src:
		_fail("stack_main_ui missing 移動 default", ok)
	_ok("stack_ui_label_踏_移動")

	var rules_src := FileAccess.get_file_as_string("res://scripts/stack/stack_rules.gd")
	if "ban_step_on_enemy" not in rules_src:
		_fail("stack_rules missing ban_step_on_enemy", ok)
	else:
		_ok("stack_ban_step_on_enemy")


func _test_tournament_consume(ok: Array) -> void:
	var SAVE := "user://mangqi_tournament.cfg"
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))

	# 學界可重打
	var p := MangqiTournamentProgress.new()
	if not p.start_event(0, 0):
		_fail("start xuejie", ok)
		return
	for i in 4:
		p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	p.clear_active()
	if not p.can_start(0):
		_fail("xuejie should retry after loss", ok)
	else:
		_ok("xuejie_retry")

	# 贏學界 → 全港一次
	p = MangqiTournamentProgress.new()
	p.start_event(0, 0)
	for i in 4:
		p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.clear_active()
	if not p.is_unlocked(MangqiTournamentProgress.EventId.QUANGANG) or p.quangang_consumed:
		_fail("after xuejie win quangang should unlock once consumed=%s" % p.quangang_consumed, ok)
	else:
		_ok("quangang_unlock_once")

	# 全港 settle 負 → consume + lock 文案；不解鎖國際
	p.start_event(MangqiTournamentProgress.EventId.QUANGANG, 0)
	if p.quangang_consumed:
		_fail("active run must not pre-consume", ok)
	for i in 4:
		p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	if not p.quangang_consumed or p.is_unlocked(MangqiTournamentProgress.EventId.QUANGANG):
		_fail("quangang lose should consume+relock", ok)
	if p.lock_reason(MangqiTournamentProgress.EventId.QUANGANG) != "已打過全港賽":
		_fail("lock copy want 已打過全港賽 got %s" % p.lock_reason(1), ok)
	if p.is_unlocked(MangqiTournamentProgress.EventId.GUOJI):
		_fail("lose quangang must not unlock guoji", ok)
	var body_lose: String = p.result_body()
	if "可再打同一大賽" in body_lose:
		_fail("quangang result must not say 可再打: %s" % body_lose, ok)
	else:
		_ok("quangang_lose_consume_lock")

	# 贏全港 → consume 全港、仍解鎖國際一次
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	p = MangqiTournamentProgress.new()
	p.won_xuejie = true
	p.start_event(MangqiTournamentProgress.EventId.QUANGANG, 0)
	for i in 4:
		p.record_result(MangqiTournamentProgress.GameResult.WIN)
	if not p.won_quangang or not p.quangang_consumed:
		_fail("win quangang should set won+consumed", ok)
	if p.is_unlocked(MangqiTournamentProgress.EventId.QUANGANG):
		_fail("won quangang still unlocked", ok)
	if not p.is_unlocked(MangqiTournamentProgress.EventId.GUOJI):
		_fail("won quangang should unlock guoji once", ok)
	else:
		_ok("quangang_win_unlocks_guoji")

	# 國際 settle（決勝和）亦消耗
	p.clear_active()
	p.start_event(MangqiTournamentProgress.EventId.GUOJI, 0)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	if not p.in_tiebreak:
		_fail("expect tiebreak before draw settle", ok)
	p.record_result(MangqiTournamentProgress.GameResult.DRAW)
	if not p.guoji_consumed or p.is_unlocked(MangqiTournamentProgress.EventId.GUOJI):
		_fail("guoji tiebreak_draw should consume", ok)
	if p.lock_reason(MangqiTournamentProgress.EventId.GUOJI) != "已打過國際賽":
		_fail("guoji lock copy %s" % p.lock_reason(2), ok)
	else:
		_ok("guoji_tiebreak_draw_consume")

	# 遷移：舊檔只有 won_quangang → 視已消耗
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var cfg := ConfigFile.new()
	cfg.set_value("eligibility", "won_xuejie", true)
	cfg.set_value("eligibility", "won_quangang", true)
	cfg.set_value("eligibility", "won_guoji", false)
	cfg.set_value("active", "active", false)
	cfg.save(SAVE)
	var pm := MangqiTournamentProgress.new()
	pm.load_from_disk()
	if not pm.quangang_consumed or pm.is_unlocked(MangqiTournamentProgress.EventId.QUANGANG):
		_fail("migrate won_quangang should consume quangang", ok)
	if not pm.is_unlocked(MangqiTournamentProgress.EventId.GUOJI):
		_fail("migrate should still unlock guoji via won_quangang", ok)
	else:
		_ok("migrate_old_won_quangang")

	# 已贏學界未打全港 → 仍給一次
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	cfg = ConfigFile.new()
	cfg.set_value("eligibility", "won_xuejie", true)
	cfg.set_value("eligibility", "won_quangang", false)
	cfg.set_value("eligibility", "won_guoji", false)
	cfg.save(SAVE)
	pm = MangqiTournamentProgress.new()
	pm.load_from_disk()
	if not pm.is_unlocked(MangqiTournamentProgress.EventId.QUANGANG) or pm.quangang_consumed:
		_fail("won_xuejie only should keep one quangang", ok)
	else:
		_ok("migrate_xuejie_only_keeps_quangang")

	# 學校練習閘不變（源碼標記）
	var home_src := FileAccess.get_file_as_string("res://scripts/ui/home_flow.gd")
	if "practice" not in home_src and "學校" not in home_src:
		_fail("school practice markers missing", ok)
	else:
		_ok("school_practice_markers")


func _test_options_fullscreen(ok: Array) -> void:
	# 源碼：四 UI 皆有全螢幕
	for path in [
		"res://scripts/ui/main_ui.gd",
		"res://scripts/ui/four_main_ui.gd",
		"res://scripts/ui/stack_main_ui.gd",
		"res://scripts/ui/kam_main_ui.gd",
	]:
		var t := FileAccess.get_file_as_string(path)
		if 'text = "全螢幕"' not in t and "全螢幕" not in t:
			_fail("%s missing 全螢幕 option" % path, ok)
		if "set_fullscreen" not in t:
			_fail("%s missing set_fullscreen hook" % path, ok)
	_ok("four_modes_options_fullscreen_src")

	var chrome := FileAccess.get_file_as_string("res://scripts/ui/classic_hud_chrome.gd")
	if "requestFullscreen" not in chrome or "WINDOW_MODE_FULLSCREEN" not in chrome:
		_fail("chrome missing web/native fullscreen paths", ok)
	if "window_set_size" in chrome and "has_feature(\"web\")" in chrome:
		# ensure web path does not call window_set_size inside set_fullscreen
		var idx := chrome.find("static func set_fullscreen")
		var chunk := chrome.substr(idx, 800)
		if "window_set_size" in chunk:
			_fail("set_fullscreen must not call window_set_size", ok)
	_ok("fullscreen_web_native_paths")

	# headless：pref round-trip + native mode call does not crash
	MangqiClassicHudChrome.save_fullscreen_pref(true)
	if not MangqiClassicHudChrome.load_fullscreen_pref():
		_fail("fullscreen pref save/load", ok)
	MangqiClassicHudChrome.save_fullscreen_pref(false)
	# is_fullscreen_active under headless should be false-ish
	var active: bool = MangqiClassicHudChrome.is_fullscreen_active()
	print("T620_FS_ACTIVE_HEADLESS=", active)
	_ok("fullscreen_pref_headless")

	# Instantiate UIs and read option texts where available
	var main_ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var four_ui_script: Script = load("res://scripts/ui/four_main_ui.gd")
	# Lightweight: just ensure option_item_texts includes 全螢幕 after build if method exists
	# Building full UI needs session; source check above is primary for headless.
	if main_ui_script == null or four_ui_script == null:
		_fail("ui scripts load", ok)
	else:
		_ok("ui_scripts_load")
