## Headless checks for UX items 1–6 (font cmap, copy, seats, overlay, confirm).
extends SceneTree

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var ok: Array = [true]
	_test_fonts(ok)
	_test_kam_char(ok)
	_test_progress_copy(ok)
	await _test_flow(ok)
	await _test_four_labels(ok)
	await _test_loading_overlay(ok)
	await _test_resign_and_kam_clock(ok)
	if ok[0]:
		print("SMOKE_UX16_OK")
		quit(0)
	else:
		print("SMOKE_UX16_FAIL")
		quit(1)


func _fail(msg: String, ok: Array) -> void:
	ok[0] = false
	push_error("UX16 FAIL: " + msg)
	print("UX16 FAIL: " + msg)


func _test_fonts(ok: Array) -> void:
	var kai: FontFile = MangqiUx16Ui.kai_font()
	if kai == null:
		_fail("kai font failed to load", ok)
		return
	var arrow := MangqiUx16Ui.missing_glyphs(kai, "→")
	if arrow.is_empty():
		_fail("kai was expected to lack →", ok)
	for s in MangqiUx16Ui.all_new_strings_for_font_check():
		if "→" in s:
			_fail("new string contains →: %s" % s, ok)
		var miss: PackedStringArray = MangqiUx16Ui.missing_glyphs(kai, s)
		if miss.size() > 0:
			_fail("kai missing glyphs in '%s': %s" % [s, str(miss)], ok)
	# 冚 and 立體
	var rules := MangqiUx16Ui.RULES_SENTENCE
	var i := rules.find("冚")
	if i < 0 or rules.unicode_at(i) != 0x519A:
		_fail("RULES_SENTENCE 冚 is not U+519A", ok)
	var j := rules.find("立體")
	if j < 0 or rules.unicode_at(j + 1) != 0x9AD4:
		_fail("RULES_SENTENCE 體 is not U+9AD4", ok)
	if ok[0]:
		var nstr := MangqiUx16Ui.all_new_strings_for_font_check().size()
		print("UX16_FONT_CMAP_OK strings=%d missing_glyphs=0 (kai Label font)" % nstr)


func _test_kam_char(ok: Array) -> void:
	var n := MangqiTournamentProgress.mode_name(MangqiTournamentProgress.ModeId.KAM)
	if n != "冚棋":
		_fail("mode name got %s" % n, ok)
	if n.unicode_at(0) != 0x519A:
		_fail("mode 冚 is not U+519A", ok)
	var stereo := MangqiTournamentProgress.mode_name(MangqiTournamentProgress.ModeId.STEREO)
	if stereo != "立體" or stereo.unicode_at(1) != 0x9AD4:
		_fail("立體 body char not U+9AD4 (%s)" % stereo, ok)


func _test_progress_copy(ok: Array) -> void:
	var p := MangqiTournamentProgress.new()
	p.start_event(0, 0)
	p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	var mid := MangqiUx16Ui.midcard_body(p)
	if mid != "經典：負。目前 0 勝。下一局：四人":
		_fail("midcard after classic loss got '%s'" % mid, ok)
	if MangqiUx16Ui.midcard_button(p) != "開始四人":
		_fail("midcard button got '%s'" % MangqiUx16Ui.midcard_button(p), ok)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	# 3 wins in 4 games: last is 冚 win, settled
	if not p.settled:
		_fail("3+ wins after 4 should settle", ok)
	p.reset_all()
	p.start_event(0, 0)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	# 3 wins after 3 games, not settled, still must play 4th
	if p.settled:
		_fail("must not settle before game 4 even with 3 wins", ok)
	var mid3 := MangqiUx16Ui.midcard_body(p)
	if "下一局：冚棋" not in mid3 or "已勝三局" not in mid3:
		_fail("3-win midcard should say finish remaining: %s" % mid3, ok)
	p.record_result(MangqiTournamentProgress.GameResult.DRAW)
	if not p.settled or not p.tournament_won:
		_fail("3 wins + draw should still win tournament", ok)
	if "勝三即贏；勝二進決勝經典" not in p.result_body():
		_fail("result body missing rule line: %s" % p.result_body(), ok)
	p.reset_all()
	p.start_event(0, 0)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	if not p.in_tiebreak:
		_fail("exactly 2 wins should enter tiebreak", ok)
	if MangqiUx16Ui.midcard_button(p) != MangqiUx16Ui.TIEBREAK_BUTTON:
		_fail("tiebreak button got %s" % MangqiUx16Ui.midcard_button(p), ok)
	var hud := MangqiUx16Ui.hud_bar_text(p)
	if hud != "學界賽  2勝  決勝  經典":
		_fail("tiebreak hud got '%s'" % hud, ok)
	# draw in a round does not change wins
	p.reset_all()
	p.start_event(0, 0)
	p.record_result(MangqiTournamentProgress.GameResult.DRAW)
	if p.win_count() != 0:
		_fail("draw must not count as a win", ok)
	var mid_d := MangqiUx16Ui.midcard_body(p)
	if "經典：和。" not in mid_d or "目前 0 勝。" not in mid_d:
		_fail("draw midcard got '%s'" % mid_d, ok)
	if "→" in MangqiUx16Ui.RETURN_CONFIRM:
		_fail("return confirm has →", ok)


func _test_flow(ok: Array) -> void:
	var root := get_root()
	var cfg := ConfigFile.new()
	cfg.set_value("eligibility", "won_xuejie", false)
	cfg.set_value("eligibility", "won_quangang", false)
	cfg.set_value("eligibility", "won_guoji", false)
	cfg.set_value("active", "active", false)
	cfg.save("user://mangqi_tournament.cfg")
	var flow_script: Script = load("res://scripts/ui/home_flow.gd")
	var flow: Control = flow_script.new()
	root.add_child(flow)
	await process_frame
	await process_frame
	flow.debug_show_map()
	await process_frame
	if not flow.debug_lock_visible(1) or not flow.debug_lock_caption_visible(1):
		_fail("全港 should show lock and persistent 請先贏學界賽", ok)
	if flow.debug_lock_caption_text(1) != "請先贏學界賽":
		_fail("全港 caption got '%s'" % flow.debug_lock_caption_text(1), ok)
	if not flow.debug_lock_visible(2) or flow.debug_lock_caption_text(2) != "請先贏全港賽":
		_fail("國際 caption got '%s'" % flow.debug_lock_caption_text(2), ok)
	# lock labels use kai
	var badge = flow._lock_quangang
	if badge:
		var lab := badge.get_node_or_null("LockLabel") as Label
		if lab:
			var miss := MangqiUx16Ui.missing_glyphs(lab.get_theme_font("font"), lab.text)
			if miss.size() > 0:
				_fail("lock badge missing glyphs %s" % str(miss), ok)
			if lab.get_theme_font("font") != MangqiUx16Ui.kai_font():
				_fail("lock badge is not using kai", ok)
	flow.debug_press_tournament(1)
	await process_frame
	if not flow.debug_notice_visible() or flow.debug_notice_text() != "請先贏學界賽":
		_fail("locked click should keep notice 請先贏學界賽 (visible=%s text=%s)" % [flow.debug_notice_visible(), flow.debug_notice_text()], ok)
	# Notice must still be there after more than 1.4s would have been (we don't wait 1.4s in CI;
	# instead assert it is not using the auto-hide hint path).
	if flow._hint and flow._hint.visible:
		_fail("lock explanation should not be the auto-hiding hint", ok)
	var nfont: Font = flow._notice_label.get_theme_font("font") if flow._notice_label else null
	var nmiss := MangqiUx16Ui.missing_glyphs(nfont, flow.debug_notice_text())
	if nmiss.size() > 0:
		_fail("notice missing glyphs %s" % str(nmiss), ok)
	flow.debug_dismiss_notice()
	await process_frame
	if flow.debug_notice_visible():
		_fail("notice should close when dismissed", ok)
	# in-progress notice glyphs
	var tour: MangqiTournamentProgress = flow.debug_tournament()
	tour.start_event(0, 0)
	tour.record_result(MangqiTournamentProgress.GameResult.LOSS)
	flow.debug_show_map()
	await process_frame
	flow.debug_press_tournament(1)
	await process_frame
	var inprog := "請先完成進行中的學界賽"
	if flow.debug_notice_text() != inprog:
		_fail("in-progress notice got '%s'" % flow.debug_notice_text(), ok)
	var imiss := MangqiUx16Ui.missing_glyphs(MangqiUx16Ui.kai_font(), flow.debug_notice_text())
	if imiss.size() > 0:
		_fail("in-progress missing glyphs %s" % str(imiss), ok)
	flow.debug_dismiss_notice()
	# continue banner
	flow.debug_press_tournament(0)
	await process_frame
	var cont := str(flow.debug_tour_banner_text())
	if cont != "繼續：學界賽｜第 2／4 局 四人":
		_fail("continue banner got '%s'" % cont, ok)
	if "→" in cont:
		_fail("continue banner has →", ok)
	# mid-card / tiebreak copy via debug after recording through public API
	flow.queue_free()
	for i in 6:
		await process_frame
		if not is_instance_valid(flow):
			break


func _test_four_labels(ok: Array) -> void:
	var root := get_root()
	var ui_script: Script = load("res://scripts/ui/four_main_ui.gd")
	var ui = ui_script.new()
	root.add_child(ui)
	await process_frame
	await process_frame
	if ui.has_method("configure_empty_seats_are_ai"):
		ui.configure_empty_seats_are_ai(false)
	if ui.has_method("configure_seats"):
		ui.configure_seats(["", "", "", ""])
	if ui.has_method("start_configured_match"):
		ui.start_configured_match(ui.session.AiLevel.MID if ui.session else 1, 0, "", [0, 1, 2, 3])
	await process_frame
	await process_frame
	if ui._seat_names.size() >= 4:
		var n0: String = str(ui._seat_names[0].text) if ui._seat_names[0] else ""
		var n2: String = str(ui._seat_names[2].text) if ui._seat_names[2] else ""
		var n1: String = str(ui._seat_names[1].text) if ui._seat_names[1] else ""
		var n3: String = str(ui._seat_names[3].text) if ui._seat_names[3] else ""
		if "你｜" in n0 or n0 == "" or n0 == "電腦":
			_fail("seat 0 should be character name only, got '%s'" % n0, ok)
		if "你｜" in n2 or n2 == "" or n2 == "電腦":
			_fail("seat 2 should be character name only, got '%s'" % n2, ok)
		if MangqiUx16Ui.you_label("金金") != "金金":
			_fail("you_label should return only the name, got '%s'" % MangqiUx16Ui.you_label("金金"), ok)
		if n1 != "電腦" or n3 != "電腦":
			_fail("AI seats should be 電腦, got '%s' / '%s'" % [n1, n3], ok)
		for nm in [n0, n1, n2, n3]:
			for bad in ["Grok", "Sai", "超Sai", "超 Sai", "Gemini", "AI"]:
				if bad in nm:
					_fail("seat label leaked %s: %s" % [bad, nm], ok)
	if ui._open_line == null or not ui._open_line.visible or "對兩席電腦" not in ui._open_line.text:
		_fail("four open sentence missing, text=%s" % (ui._open_line.text if ui._open_line else "null"), ok)
	if "→" in (ui._open_line.text if ui._open_line else ""):
		_fail("open sentence has →", ok)
	var omiss := MangqiUx16Ui.missing_glyphs(MangqiUx16Ui.kai_font(), ui._open_line.text if ui._open_line else "")
	if omiss.size() > 0:
		_fail("open sentence missing glyphs %s" % str(omiss), ok)
	ui.queue_free()
	await process_frame


func _test_loading_overlay(ok: Array) -> void:
	var root := get_root()
	var overlay := MangqiMatchLoadingOverlay.new()
	root.add_child(overlay)
	await process_frame
	if overlay.mouse_filter != Control.MOUSE_FILTER_STOP:
		_fail("loading overlay mouse_filter should be STOP", ok)
	var dim := overlay.get_node_or_null("Dim") as ColorRect
	if dim == null:
		_fail("loading overlay missing Dim", ok)
	elif dim.color.a < 0.999:
		_fail("loading dim alpha should be 1, got %s" % dim.color.a, ok)
	overlay.set_progress(0.96)
	if overlay._bar == null or abs(overlay._bar.value - 96.0) > 0.01:
		_fail("96%% bar value got %s" % (overlay._bar.value if overlay._bar else -1), ok)
	if overlay._label == null or overlay._label.text != "96%":
		_fail("96%% label got %s" % (overlay._label.text if overlay._label else ""), ok)
	var tmiss := MangqiUx16Ui.missing_glyphs(overlay._title.get_theme_font("font") if overlay._title else null, overlay._title.text if overlay._title else "")
	if tmiss.size() > 0:
		_fail("loading title missing glyphs %s" % str(tmiss), ok)
	overlay.queue_free()
	await process_frame


func _test_resign_and_kam_clock(ok: Array) -> void:
	var root := get_root()
	# Return confirm exact string
	if MangqiUx16Ui.RETURN_CONFIRM != "退出本局將記為負，並進入下一局。\n確定？":
		_fail("return confirm text drifted: %s" % MangqiUx16Ui.RETURN_CONFIRM, ok)
	if not MangqiUx16Ui.RETURN_CONFIRM.ends_with("\n確定？") or "\n" not in MangqiUx16Ui.RETURN_CONFIRM:
		_fail("RETURN_CONFIRM must keep 確定？ on its own line: %s" % MangqiUx16Ui.RETURN_CONFIRM.replace("\n", "\\n"), ok)
	# Kam clock: running then stop must not jump to 00:00
	var kam_script: Script = load("res://scripts/ui/kam_main_ui.gd")
	var kam = kam_script.new()
	root.add_child(kam)
	await process_frame
	await process_frame
	# Backdate must stay non-negative: get_ticks_msec() is often <65s in this smoke.
	var now_msec: int = Time.get_ticks_msec()
	var back_msec: int = 5000 if now_msec > 5000 else maxi(now_msec - 200, 1000)
	if kam.has_method("_start_clock"):
		kam._start_clock()
	kam._clock_start_msec = Time.get_ticks_msec() - back_msec
	if kam._clock_start_msec < 1:
		kam._clock_start_msec = 1
	kam._clock_running = true
	kam._clock_frozen_sec = 0
	if kam.has_method("_refresh_clock_label"):
		kam._refresh_clock_label()
	var running_txt: String = str(kam._clock_label.text) if kam._clock_label else ""
	if running_txt == "00:00" or running_txt == "":
		_fail("kam running clock should not be 00:00, got %s (elapsed=%s start=%s now=%s)" % [running_txt, str(kam.elapsed_seconds()), str(kam._clock_start_msec), str(Time.get_ticks_msec())], ok)
	if kam.has_method("_stop_clock"):
		kam._stop_clock()
	var stopped: String = str(kam._clock_label.text) if kam._clock_label else ""
	if stopped == "00:00":
		_fail("kam end clock reset to 00:00 (was %s, frozen=%s)" % [running_txt, str(kam._clock_frozen_sec)], ok)
	print("kam clock running=%s stopped=%s frozen_sec=%s" % [running_txt, stopped, str(kam._clock_frozen_sec)])
	# Resign confirm stops clock
	if kam.has_method("_pause_for_dialog"):
		kam._clock_running = true
		kam._clock_start_msec = Time.get_ticks_msec()
		kam._pause_for_dialog()
		if kam._clock_running:
			_fail("kam resign/pause should stop the clock", ok)
		if not kam._ui_paused:
			_fail("kam resign/pause should set _ui_paused", ok)
		kam._on_confirm_cancelled()
		# no session started, cancel should clear pause
	# Classic resign confirm text and style (not AcceptDialog)
	var main_script: Script = load("res://scripts/ui/main_ui.gd")
	var main = main_script.new()
	root.add_child(main)
	await process_frame
	await process_frame
	if main._resign_confirm:
		main._resign_confirm.prompt(MangqiUx16Ui.RESIGN_CONFIRM)
		await process_frame
		if main._resign_confirm._label.text != "確定認輸？":
			_fail("resign text got %s" % main._resign_confirm._label.text, ok)
		if not (main._resign_confirm is Control) or main._resign_confirm is AcceptDialog:
			_fail("resign confirm must not be AcceptDialog", ok)
	# Overlay result opacity helper exists
	if not main.has_method("_opaque_end_overlay_if_tournament"):
		_fail("classic missing opaque end helper", ok)
	if not kam.has_method("_opaque_end_overlay_if_tournament"):
		_fail("kam missing opaque end helper", ok)
	kam.queue_free()
	main.queue_free()
	await process_frame
