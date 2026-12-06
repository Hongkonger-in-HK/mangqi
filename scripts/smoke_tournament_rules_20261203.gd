## Headless tests for map-tournament rules, unlocks, persist, locks, and settlement.
## Marker: SMOKE_TOURNAMENT_RULES_20261203_OK
extends SceneTree

const SAVE := "user://mangqi_tournament.cfg"

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String, ok: Array) -> void:
	push_error("FAIL tournament: " + msg)
	ok[0] = false

func _run() -> void:
	var ok := [true]
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))

	# --- Mode name codepoint ---
	var kam_name := MangqiTournamentProgress.mode_name(MangqiTournamentProgress.ModeId.KAM)
	if kam_name != "冚棋":
		_fail("mode name %s" % kam_name, ok)
	if kam_name.length() < 1 or kam_name.unicode_at(0) != 0x519A:
		_fail("冚 is not U+519A in %s" % kam_name, ok)
	if "冪" in kam_name or "幂" in kam_name:
		_fail("forbidden character in mode name", ok)

	# --- Diff mapping: 學界低 / 全港中 / 國際高 ; school 0高 1中 2低 ---
	if MangqiTournamentProgress.difficulty_for_event(0) != 2:
		_fail("學界 diff not 低(2)", ok)
	if MangqiTournamentProgress.difficulty_for_event(1) != 1:
		_fail("全港 diff not 中(1)", ok)
	if MangqiTournamentProgress.difficulty_for_event(2) != 0:
		_fail("國際 diff not 高(0)", ok)
	if MangqiTournamentProgress.difficulty_label(0) != "高" or MangqiTournamentProgress.difficulty_label(1) != "中" or MangqiTournamentProgress.difficulty_label(2) != "低":
		_fail("diff labels", ok)
	# Labels must not include engine names
	for i in 3:
		var lab := MangqiTournamentProgress.difficulty_label(i)
		if "Sai" in lab or "Grok" in lab or "Gemini" in lab or "引擎" in lab:
			_fail("engine name in label %s" % lab, ok)

	# --- Sequence classic → four → 立體 → 冚 ---
	var seq: Array = []
	for i in 4:
		seq.append(MangqiTournamentProgress.rr_mode_at(i))
	if seq != [0, 1, 2, 3]:
		_fail("mode order %s" % str(seq), ok)

	# --- Must play 4 even after 3 wins ---
	var p := MangqiTournamentProgress.new()
	p.start_event(0, 0)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	if p.settled or p.results.size() != 3 or p.current_mode() != MangqiTournamentProgress.ModeId.KAM:
		_fail("should still play 4th after 3 wins (mode=%s settled=%s n=%d)" % [p.current_mode(), p.settled, p.results.size()], ok)
	p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	if not p.settled or not p.tournament_won or p.settlement_kind != "win":
		_fail("3 wins + 1 loss should win the tournament", ok)

	# --- 3 or 4 wins = win; 0 or 1 = lose; exactly 2 = tiebreak ---
	p = MangqiTournamentProgress.new()
	p.start_event(0, 0)
	for i in 4:
		p.record_result(MangqiTournamentProgress.GameResult.WIN)
	if not p.tournament_won or p.in_tiebreak:
		_fail("4 wins should win, no tiebreak", ok)

	p = MangqiTournamentProgress.new()
	p.start_event(0, 0)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	for i in 3:
		p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	if p.tournament_won or p.settlement_kind != "lose" or p.in_tiebreak:
		_fail("1 win should lose", ok)

	p = MangqiTournamentProgress.new()
	p.start_event(0, 0)
	for i in 4:
		p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	if p.tournament_won or p.settlement_kind != "lose":
		_fail("0 wins should lose", ok)

	# Exactly 2 wins → classic tiebreak, same event diff
	p = MangqiTournamentProgress.new()
	p.won_xuejie = true
	if not p.start_event(MangqiTournamentProgress.EventId.QUANGANG, 1):
		_fail("should start 全港 after 學界 win", ok)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	if not p.in_tiebreak or p.settled or p.current_mode() != MangqiTournamentProgress.ModeId.CLASSIC:
		_fail("exactly 2 wins should enter classic tiebreak", ok)
	if MangqiTournamentProgress.difficulty_for_event(p.event_id) != 1:
		_fail("tiebreak must keep 全港 mid diff", ok)
	# Tiebreak win = tournament win, unlocks 國際
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	if not p.settled or not p.tournament_won or p.in_tiebreak or not p.won_quangang:
		_fail("tiebreak win should win tournament and unlock 國際", ok)
	if not p.is_unlocked(MangqiTournamentProgress.EventId.GUOJI):
		_fail("國際 not unlocked after 全港 win", ok)

	# Tiebreak loss = tournament loss, no unlock
	p = MangqiTournamentProgress.new()
	p.start_event(0, 0)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	if p.tournament_won or p.settlement_kind != "lose" or p.won_xuejie:
		_fail("tiebreak loss should be a tournament loss without unlock", ok)

	# Tiebreak draw = not a win, no auto rematch, no unlock (偏差／待 Jacky 定)
	p = MangqiTournamentProgress.new()
	p.start_event(0, 0)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	p.record_result(MangqiTournamentProgress.GameResult.DRAW)
	if not p.in_tiebreak:
		_fail("2 wins should still tiebreak when the other two are loss+draw", ok)
	p.record_result(MangqiTournamentProgress.GameResult.DRAW)
	if p.tournament_won or p.settlement_kind != "tiebreak_draw" or p.in_tiebreak or p.won_xuejie:
		_fail("tiebreak draw must not win, not rematch, not unlock (kind=%s won=%s tb=%s)" % [p.settlement_kind, p.tournament_won, p.in_tiebreak], ok)
	if "未贏得大賽" not in p.result_body():
		_fail("tiebreak draw result text: %s" % p.result_body(), ok)

	# Round-robin draw is neither win nor loss and is not replayed
	p = MangqiTournamentProgress.new()
	p.start_event(0, 0)
	p.record_result(MangqiTournamentProgress.GameResult.DRAW)
	if p.win_count() != 0 or p.results.size() != 1 or p.current_mode() != MangqiTournamentProgress.ModeId.FOUR:
		_fail("RR draw should advance to next mode without a win", ok)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.DRAW)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	# wins=2 → tiebreak (draws ignored)
	if not p.in_tiebreak or p.win_count() != 2:
		_fail("two wins and two draws should tiebreak, wins=%d tb=%s" % [p.win_count(), p.in_tiebreak], ok)

	# Resign / quit counts as a loss
	p = MangqiTournamentProgress.new()
	p.start_event(0, 0)
	p.record_quit_as_loss()
	if p.results.size() != 1 or int(p.results[0]) != MangqiTournamentProgress.GameResult.LOSS:
		_fail("quit should count as a loss", ok)

	# No rematch mid-tournament
	p = MangqiTournamentProgress.new()
	p.start_event(0, 0)
	if p.allow_rematch():
		_fail("tournament must not offer rematch", ok)

	# Unlock: 學界 always; 全港 after 學界 win; 國際 after 全港 win
	p = MangqiTournamentProgress.new()
	if not p.is_unlocked(0) or p.is_unlocked(1) or p.is_unlocked(2):
		_fail("initial unlocks", ok)
	if p.lock_reason(1) != "請先贏學界賽" or p.lock_reason(2) != "請先贏全港賽":
		_fail("lock reasons %s / %s" % [p.lock_reason(1), p.lock_reason(2)], ok)
	if p.lock_reason(1) == "開發中" or p.lock_reason(2) == "開發中":
		_fail("locked toast must not be only 開發中", ok)
	# Losing allows retrying the same event
	p.start_event(0, 0)
	for i in 4:
		p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	if not p.settled or p.won_xuejie:
		_fail("loss should not unlock", ok)
	p.clear_active()
	if not p.can_start(0) or p.is_unlocked(1):
		_fail("can retry 學界 after a loss", ok)

	# Persist across reload
	p = MangqiTournamentProgress.new()
	p.start_event(0, 0)
	for i in 4:
		p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.clear_active()
	var p2 := MangqiTournamentProgress.new()
	p2.load_from_disk()
	if not p2.won_xuejie or not p2.is_unlocked(1) or p2.is_unlocked(2):
		_fail("persist 學界 win / 全港 unlock", ok)
	# Mid-run persist
	p2.start_event(1, 2)
	p2.record_result(MangqiTournamentProgress.GameResult.WIN)
	p2.record_result(MangqiTournamentProgress.GameResult.DRAW)
	var p3 := MangqiTournamentProgress.new()
	p3.load_from_disk()
	if not p3.active or p3.event_id != 1 or p3.char_id != 2 or p3.results.size() != 2 or p3.current_mode() != 2:
		_fail("persist in-progress 全港 (event=%s n=%s mode=%s)" % [p3.event_id, p3.results.size(), p3.current_mode()], ok)

	# --- UI: locks, toast, character once, no 開發中 for locked ---
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var flow_script: Script = load("res://scripts/ui/home_flow.gd")
	var flow: Control = flow_script.new()
	root.add_child(flow)
	await process_frame
	await process_frame
	flow.debug_show_map()
	await process_frame
	if flow.debug_lock_visible(1) != true or flow.debug_lock_visible(2) != true:
		_fail("locked buildings should show a lock (全港=%s 國際=%s)" % [flow.debug_lock_visible(1), flow.debug_lock_visible(2)], ok)
	if flow.debug_lock_visible(0):
		_fail("學界 must not show a lock", ok)
	flow.debug_press_tournament(1)
	await process_frame
	var toast: String = str(flow.debug_last_toast())
	if toast != "請先贏學界賽":
		_fail("locked 全港 toast got '%s'" % toast, ok)
	if toast == "開發中":
		_fail("locked event flashed only 開發中", ok)
	flow.debug_press_tournament(2)
	await process_frame
	if flow.debug_last_toast() != "請先贏全港賽":
		_fail("locked 國際 toast got '%s'" % flow.debug_last_toast(), ok)
	# 學界 always playable → char select, banner, one character
	flow.debug_press_tournament(0)
	await process_frame
	if flow._screen != flow.Screen.CHAR:
		_fail("學界 should open character select, screen=%s" % flow._screen, ok)
	if flow._player != flow.PlayerChoice.SOLO:
		_fail("tournament must pick one character (solo)", ok)
	var banner: String = str(flow.debug_tour_banner_text())
	if "學界賽" not in banner or "低" not in banner:
		_fail("banner should show event and 低: %s" % banner, ok)
	if "Sai" in banner or "Grok" in banner or "Gemini" in banner:
		_fail("banner leaked engine name: %s" % banner, ok)
	if "→" in banner:
		_fail("banner must not use →: %s" % banner, ok)
	if banner != "學界賽｜難度低｜第 1／4 局 經典":
		_fail("banner format got '%s'" % banner, ok)
	var rules: String = str(flow.debug_tour_rules_text()) if flow.has_method("debug_tour_rules_text") else ""
	if rules != MangqiUx16Ui.RULES_SENTENCE:
		_fail("rules sentence got '%s'" % rules, ok)
	if rules.find("冚") < 0 or rules.unicode_at(rules.find("冚")) != 0x519A:
		_fail("rules 冚 not U+519A", ok)
	if flow.has_method("debug_notice_visible") and not flow.debug_notice_visible():
		# previous lock click notice may have been left up; dismiss if needed
		pass
	if flow.has_method("debug_lock_caption_visible"):
		# After leaving map, captions hide; go back to check persistency later.
		pass
	# Unlock visual after a recorded win + reload
	flow.queue_free()
	await process_frame
	var won := MangqiTournamentProgress.new()
	won.won_xuejie = true
	won.save()
	var flow2: Control = flow_script.new()
	root.add_child(flow2)
	await process_frame
	flow2.debug_show_map()
	await process_frame
	if flow2.debug_lock_visible(1):
		_fail("全港 should look unlocked after 學界 win", ok)
	if not flow2.debug_lock_visible(2):
		_fail("國際 should still look locked", ok)
	flow2.queue_free()

	# Four-player school/tournament solo: player seats 0 and 2 vs AI (not 1 vs 3).
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.skip_boot_home = true
	home.force_web_guest = true
	root.add_child(home)
	await process_frame
	home.start_school_flow_match(1, false, 2, 0, -1, -1)
	await process_frame
	await process_frame
	var fui = home._four_match_ui
	if fui == null or fui.session == null:
		_fail("four match not started for seat check", ok)
	else:
		var sess = fui.session
		if not sess._seat_has_human_controller(0) or not sess._seat_has_human_controller(2):
			_fail("player must control seats 0 and 2", ok)
		if sess._seat_has_human_controller(1) or sess._seat_has_human_controller(3):
			_fail("right-half seats must stay AI (not 1 human vs 3 AI / not all human)", ok)
	home.queue_free()

	if ok[0]:
		print("SMOKE_TOURNAMENT_RULES_20261203_OK")
		quit(0)
	else:
		print("SMOKE_TOURNAMENT_RULES_20261203_FAIL")
		quit(1)
