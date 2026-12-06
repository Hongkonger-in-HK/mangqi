## 學校＝練習區：大賽進行中可進學校，勝負不計進大賽。取代 A–G 的 C 擋學校。
extends SceneTree

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var ok: Array = [true]
	await _test_school_open_and_practice(ok)
	if ok[0]:
		print("SMOKE_SCHOOL_PRACTICE_20261204_OK")
		quit(0)
	else:
		print("SMOKE_SCHOOL_PRACTICE_20261204_FAIL")
		quit(1)


func _fail(msg: String, ok: Array) -> void:
	ok[0] = false
	push_error("SCHOOL FAIL: " + msg)
	print("SCHOOL FAIL: " + msg)


func _reset_tour_cfg() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("eligibility", "won_xuejie", false)
	cfg.set_value("eligibility", "won_quangang", false)
	cfg.set_value("eligibility", "won_guoji", false)
	cfg.set_value("active", "active", false)
	cfg.save("user://mangqi_tournament.cfg")


func _wait_battle(flow: Control, frames: int = 180) -> bool:
	for i in frames:
		await process_frame
		if flow._battle_home != null and is_instance_valid(flow._battle_home):
			return true
	return flow._battle_home != null and is_instance_valid(flow._battle_home)


func _snapshot(tour: MangqiTournamentProgress) -> Dictionary:
	return {
		"active": tour.active,
		"settled": tour.settled,
		"results": tour.results.duplicate(),
		"event_id": tour.event_id,
		"in_tiebreak": tour.in_tiebreak,
		"opponent_ids": tour.opponent_ids.duplicate(),
		"won_xuejie": tour.won_xuejie if "won_xuejie" in tour else false,
	}


func _same_progress(a: Dictionary, tour: MangqiTournamentProgress, ok: Array, tag: String) -> void:
	if tour.active != a["active"] or tour.settled != a["settled"]:
		_fail("%s active/settled changed active=%s settled=%s" % [tag, tour.active, tour.settled], ok)
	if tour.results != a["results"]:
		_fail("%s results changed %s -> %s" % [tag, str(a["results"]), str(tour.results)], ok)
	if tour.event_id != a["event_id"] or tour.in_tiebreak != a["in_tiebreak"]:
		_fail("%s event/tiebreak changed" % tag, ok)
	if tour.opponent_ids != a["opponent_ids"]:
		_fail("%s opponent_ids changed %s -> %s" % [tag, str(a["opponent_ids"]), str(tour.opponent_ids)], ok)


func _test_school_open_and_practice(ok: Array) -> void:
	_reset_tour_cfg()
	var root := get_root()
	var flow_script: Script = load("res://scripts/ui/home_flow.gd")
	var flow: Control = flow_script.new()
	root.add_child(flow)
	await process_frame
	await process_frame
	var tour: MangqiTournamentProgress = flow.debug_tournament()
	if not tour.start_event(0, 0):
		_fail("could not start 學界賽", ok)
		flow.queue_free()
		return
	tour.record_result(MangqiTournamentProgress.GameResult.LOSS)
	if tour.results.size() != 1 or not tour.active or tour.settled:
		_fail("setup: expected 1 result still active, got %s active=%s" % [str(tour.results), tour.active], ok)
	var snap: Dictionary = _snapshot(tour)

	# 1. 學界進行中（已 1 局）點學校 → 開選單，無「請先完成」
	flow.debug_show_map()
	await process_frame
	flow.debug_open_school()
	await process_frame
	await process_frame
	if flow._screen != flow.Screen.SCHOOL:
		_fail("1: school menu not open, screen=%s" % str(flow._screen), ok)
	if flow.debug_notice_visible() and ("請先完成進行中的" in flow.debug_notice_text()):
		_fail("1: school blocked with '%s'" % flow.debug_notice_text(), ok)
	print("SCHOOL_PRACTICE_OPEN_OK screen=SCHOOL notice=", flow.debug_notice_text())

	# 點另一場大賽仍應提示請先完成（大賽入口不變）
	flow.debug_show_map()
	await process_frame
	flow.debug_press_tournament(1)
	await process_frame
	if flow.debug_notice_text() != "請先完成進行中的學界賽":
		_fail("other event should still notice, got '%s'" % flow.debug_notice_text(), ok)
	else:
		print("SCHOOL_OTHER_EVENT_STILL_BLOCKED_OK")
	flow.debug_dismiss_notice()
	await process_frame

	# 2. 學校單人經典開局 → tournament=false、對手電腦、無大賽小條
	flow.debug_open_school()
	await process_frame
	flow.debug_set_player(0)
	if flow.has_method("_on_mode"):
		flow._on_mode(0)
	flow.debug_open_char()
	await process_frame
	if flow._tour_picking or flow._tour_continuing or flow._from_tournament:
		_fail("2: school char still has tour flags picking=%s continuing=%s from=%s" % [flow._tour_picking, flow._tour_continuing, flow._from_tournament], ok)
	if flow._picked.is_empty():
		flow.debug_select_char(0)
		await process_frame
	flow.debug_start_match()
	print("SCHOOL_LAUNCH_PENDING tournament=", flow._pending_start.get("tournament", "empty"), " pending=", flow._pending_start)
	var launched: bool = await _wait_battle(flow)
	if not launched:
		_fail("2: school classic did not launch", ok)
	else:
		var home = flow._battle_home
		if bool(home.get("school_flow_tournament")):
			_fail("2: school_flow_tournament must be false", ok)
		var ids = home.get("school_flow_opponent_ids")
		if ids != null and ids.size() > 0:
			_fail("2: school must not fill tournament opponent ids: %s" % str(ids), ok)
		var ui = home.get("_match_ui")
		var opp := ""
		var hud_vis := false
		var hud_txt := ""
		if ui:
			if ui.get("_name_right"):
				opp = str(ui._name_right.text)
			if ui.get("_tour_hud"):
				hud_vis = bool(ui._tour_hud.visible)
				hud_txt = str(ui._tour_hud.text)
			if bool(ui.get("tournament_match")):
				_fail("2: classic tournament_match should be false", ok)
		if opp != MangqiUx16Ui.COMPUTER_LABEL and opp != "電腦":
			_fail("2: opponent should be 電腦, got '%s'" % opp, ok)
		if hud_vis and hud_txt != "":
			_fail("2: tournament HUD should not show on practice, visible=%s text=%s" % [hud_vis, hud_txt], ok)
		print("SCHOOL_PRACTICE_LAUNCH_OK tournament=false opp=", opp, " hud_vis=", hud_vis, " hud=", hud_txt)

		# 認輸後 results / active 不變
		if ui and ui.has_method("_on_resign_confirmed"):
			ui._on_resign_confirmed()
			await process_frame
			await process_frame
		_same_progress(snap, tour, ok, "after resign")
		print("SCHOOL_PRACTICE_RESIGN_UNCHANGED_OK results=", tour.results, " active=", tour.active)

		# 再保險：即使誤觸 advance 發送信號，守衛也不得記入
		if home.has_method("_emit_tournament_advance"):
			home._emit_tournament_advance(ui, false)
			home._emit_tournament_advance(ui, true)
			await process_frame
		_same_progress(snap, tour, ok, "after emit guard")
		print("SCHOOL_PRACTICE_RESULTS_UNCHANGED_OK results=", tour.results, " active=", tour.active)

		# 回學校（練習局返回選單）
		flow.debug_return_from_match()
		await process_frame
		await process_frame
		if flow._screen != flow.Screen.SCHOOL:
			_fail("practice return should go to school, screen=%s" % str(flow._screen), ok)
		else:
			print("SCHOOL_PRACTICE_RETURN_SCHOOL_OK")

	# 3. 回地圖，點學界仍續打下一局
	flow.debug_show_map()
	await process_frame
	flow.debug_press_tournament(0)
	await process_frame
	await process_frame
	if flow._screen != flow.Screen.CHAR:
		_fail("3: continue should open char, screen=%s" % str(flow._screen), ok)
	if not flow._tour_continuing:
		_fail("3: should be tour continuing", ok)
	var banner := str(flow.debug_tour_banner_text())
	if "第 2／4 局" not in banner and "第 2/4 局" not in banner:
		_fail("3: continue banner should be game 2, got '%s'" % banner, ok)
	print("SCHOOL_PRACTICE_CONTINUE_AFTER_OK banner=", banner, " continuing=", flow._tour_continuing)

	# 4. 續打選角 → 回地圖 → 進學校 → 再開局仍是練習
	# 先從選角返回地圖（大賽返回，不是進學校）
	flow._on_back()
	await process_frame
	if flow._screen != flow.Screen.MAP:
		# 再強制回地圖
		flow.debug_show_map()
		await process_frame
	flow.debug_open_school()
	await process_frame
	if flow._screen != flow.Screen.SCHOOL:
		_fail("4: school after continue-char should open, screen=%s" % str(flow._screen), ok)
	if flow._tour_continuing or flow._tour_picking or flow._from_tournament:
		_fail("4: flags not cleared after school entry continuing=%s picking=%s from=%s" % [flow._tour_continuing, flow._tour_picking, flow._from_tournament], ok)
	flow.debug_set_player(0)
	if flow.has_method("_on_mode"):
		flow._on_mode(0)
	flow.debug_open_char()
	await process_frame
	if flow._picked.is_empty():
		flow.debug_select_char(0)
		await process_frame
	flow.debug_start_match()
	print("SCHOOL_FROM_CONTINUE_PENDING tournament=", flow._pending_start.get("tournament", "empty"))
	if bool(flow._pending_start.get("tournament", false)):
		_fail("4: pending tournament must be false for school launch after continue-char", ok)
	var launched2: bool = await _wait_battle(flow)
	if not launched2:
		_fail("4: school launch after continue-char failed", ok)
	else:
		var home2 = flow._battle_home
		if bool(home2.get("school_flow_tournament")):
			_fail("4: school_flow_tournament true after continue-char → school", ok)
		var ids2 = home2.get("school_flow_opponent_ids")
		if ids2 != null and ids2.size() > 0:
			_fail("4: must not draw tournament opponents: %s" % str(ids2), ok)
		var ui2 = home2.get("_match_ui")
		var opp2 := ""
		if ui2 and ui2.get("_name_right"):
			opp2 = str(ui2._name_right.text)
		if opp2 != "" and opp2 != "電腦" and opp2 != MangqiUx16Ui.COMPUTER_LABEL:
			_fail("4: opponent should be 電腦, got '%s'" % opp2, ok)
		if ui2 and ui2.get("_tour_hud") and ui2._tour_hud.visible and str(ui2._tour_hud.text) != "":
			_fail("4: HUD shown on practice after continue-char: %s" % ui2._tour_hud.text, ok)
		print("SCHOOL_PRACTICE_FROM_CONTINUE_CHAR_OK tournament=false opp=", opp2)
	_same_progress(snap, tour, ok, "after second school launch")
	flow.queue_free()
	for i in 8:
		await process_frame
