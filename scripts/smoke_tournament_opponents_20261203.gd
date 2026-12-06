## Headless checks for tournament opponent draw / persist / fonts / non-tournament fallback.
extends SceneTree

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var ok: Array = [true]
	_test_roster_and_fonts(ok)
	_test_event_pools(ok)
	_test_four_distinct(ok)
	_test_persist_and_redraw(ok)
	await _test_ui_tournament_and_normal(ok)
	if ok[0]:
		print("SMOKE_TOURNAMENT_OPPONENTS_20261203_OK")
		quit(0)
	else:
		print("SMOKE_TOURNAMENT_OPPONENTS_20261203_FAIL")
		quit(1)


func _fail(msg: String, ok: Array) -> void:
	ok[0] = false
	push_error("OPP FAIL: " + msg)
	print("OPP FAIL: " + msg)


func _test_roster_and_fonts(ok: Array) -> void:
	if MangqiTournamentOpponents.ROSTER.size() != 30:
		_fail("roster size %s" % MangqiTournamentOpponents.ROSTER.size(), ok)
	var kai := MangqiUx16Ui.kai_font()
	var yuan := MangqiClassicHudChrome.display_font()
	if kai == null or yuan == null:
		_fail("kai or yuan failed to load", ok)
		return
	for row in MangqiTournamentOpponents.ROSTER:
		var nm: String = str(row["name"])
		var miss_k: PackedStringArray = MangqiUx16Ui.missing_glyphs(kai, nm)
		var miss_y: PackedStringArray = MangqiUx16Ui.missing_glyphs(yuan, nm)
		if miss_k.size() > 0:
			_fail("kai missing in %s '%s': %s" % [row["id"], nm, str(miss_k)], ok)
		if miss_y.size() > 0:
			_fail("yuan missing in %s '%s': %s" % [row["id"], nm, str(miss_y)], ok)
		if "→" in nm:
			_fail("name has →: %s" % nm, ok)
	# display_name short names only for the four specified IDs; ROSTER name stays TSV.
	var shorts := {"國際01": "Sophie", "國際02": "Callum", "國際06": "Finley", "國際09": "Nina"}
	for oid in shorts:
		var dn: String = MangqiTournamentOpponents.display_name(oid)
		var raw: String = ""
		for row in MangqiTournamentOpponents.ROSTER:
			if str(row["id"]) == oid:
				raw = str(row["name"])
				break
		if dn != shorts[oid]:
			_fail("display_name(%s) expected %s, got %s" % [oid, shorts[oid], dn], ok)
		if raw == dn or raw == "":
			_fail("ROSTER name for %s should stay TSV full name, got '%s'" % [oid, raw], ok)
	if MangqiTournamentOpponents.display_name("國際03") != "Camille Morel":
		_fail("Camille Morel must stay full, got %s" % MangqiTournamentOpponents.display_name("國際03"), ok)
	if MangqiTournamentOpponents.display_name("國際10") != "小川颯":
		_fail("小川颯 must stay, got %s" % MangqiTournamentOpponents.display_name("國際10"), ok)
	var sentence := MangqiUx16Ui.four_open_sentence("金金", "樂天", "Sophie", "小川颯")
	if "對兩席電腦" in sentence or "→" in sentence or "〔" in sentence:
		_fail("open sentence bad: %s" % sentence, ok)
	if "Sophie Brennan" in sentence:
		_fail("open sentence still has full Sophie Brennan: %s" % sentence, ok)
	var smiss := MangqiUx16Ui.missing_glyphs(kai, sentence)
	if smiss.size() > 0:
		_fail("kai missing in open sentence: %s" % str(smiss), ok)
	print("OPP_FONT_CMAP_OK names=30 kai+yuan missing=0")


func _test_event_pools(ok: Array) -> void:
	var evs: Array = [
		MangqiTournamentProgress.EventId.XUEJIE,
		MangqiTournamentProgress.EventId.QUANGANG,
		MangqiTournamentProgress.EventId.GUOJI,
	]
	for ev in evs:
		var pool := MangqiTournamentOpponents.ids_for_event(ev)
		if pool.size() != 10:
			_fail("pool %s size %s" % [MangqiTournamentProgress.event_name(ev), pool.size()], ok)
		for i in 80:
			var one := MangqiTournamentOpponents.draw_ids(ev, 1)
			if one.size() != 1 or not MangqiTournamentOpponents.belongs_to_event(one[0], ev):
				_fail("draw left home pool event=%s id=%s" % [ev, str(one)], ok)
				break
		print("TOURNAMENT_OPP_POOL_OK event=%s n=10 sample=%s" % [MangqiTournamentProgress.event_name(ev), ",".join(MangqiTournamentOpponents.draw_ids(ev, 2))])


func _test_four_distinct(ok: Array) -> void:
	for ev in [0, 1, 2]:
		for i in 40:
			var two := MangqiTournamentOpponents.draw_ids(ev, 2)
			if two.size() != 2 or two[0] == two[1]:
				_fail("four draw not two distinct: %s ev=%s" % [str(two), ev], ok)
				return
			if not MangqiTournamentOpponents.belongs_to_event(two[0], ev) or not MangqiTournamentOpponents.belongs_to_event(two[1], ev):
				_fail("four draw crossed events: %s ev=%s" % [str(two), ev], ok)
				return
	print("OPP_FOUR_DISTINCT_OK")


func _test_persist_and_redraw(ok: Array) -> void:
	var cfg_path := "user://mangqi_tournament.cfg"
	var p := MangqiTournamentProgress.new()
	p.start_event(0, 0)
	var a: PackedStringArray = p.ensure_opponents(1)
	print("TOURNAMENT_OPP_DRAW event=學界賽 game=0 ids=%s" % ",".join(a))
	if a.size() != 1 or not str(a[0]).begins_with("學界"):
		_fail("學界 draw %s" % str(a), ok)
	var b: PackedStringArray = p.ensure_opponents(1)
	if b != a:
		_fail("same game should reuse, got %s then %s" % [str(a), str(b)], ok)
	# Simulate reload from disk.
	var p2 := MangqiTournamentProgress.new()
	p2.load_from_disk()
	var c: PackedStringArray = p2.ensure_opponents(1)
	if c != a:
		_fail("reload should reuse %s got %s" % [str(a), str(c)], ok)
	print("OPP_PERSIST_OK ids=%s" % ",".join(a))
	# Next game redraws (may rarely match, so force index change and allow equal but must call draw path; check index).
	p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	var d: PackedStringArray = p.ensure_opponents(1)
	if p.opponent_game_index != 1:
		_fail("next game index expected 1 got %s" % p.opponent_game_index, ok)
	print("TOURNAMENT_OPP_DRAW event=學界賽 game=1 ids=%s" % ",".join(d))
	# Unlock 全港 / 國際 the same way a real win would, then start a new event.
	p.won_xuejie = true
	if not p.start_event(1, 0):
		_fail("could not start 全港 after unlock", ok)
	var e: PackedStringArray = p.ensure_opponents(1)
	if e.size() != 1 or not str(e[0]).begins_with("全港"):
		_fail("全港 should draw 全港*, got %s" % str(e), ok)
	print("TOURNAMENT_OPP_DRAW event=全港賽 game=0 ids=%s" % ",".join(e))
	p.won_quangang = true
	if not p.start_event(2, 0):
		_fail("could not start 國際 after unlock", ok)
	var f: PackedStringArray = p.ensure_opponents(2)
	if f.size() != 2 or f[0] == f[1] or not str(f[0]).begins_with("國際") or not str(f[1]).begins_with("國際"):
		_fail("國際 four draw %s" % str(f), ok)
	print("TOURNAMENT_OPP_DRAW event=國際賽 game=0 ids=%s" % ",".join(f))
	# 決勝和棋 handling unchanged
	p.start_event(0, 0)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.WIN)
	p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	p.record_result(MangqiTournamentProgress.GameResult.LOSS)
	if not p.in_tiebreak:
		_fail("should be in tiebreak after 2-2", ok)
	p.record_result(MangqiTournamentProgress.GameResult.DRAW)
	if p.settlement_kind != "tiebreak_draw" or p.tournament_won:
		_fail("決勝和棋 drifted: %s won=%s" % [p.settlement_kind, p.tournament_won], ok)
	print("OPP_TIEBREAK_DRAW_UNCHANGED_OK")


func _test_ui_tournament_and_normal(ok: Array) -> void:
	var root := get_root()
	# Non-tournament classic: 電腦 + grok path (no tournament ids).
	var main_script: Script = load("res://scripts/ui/main_ui.gd")
	var main = main_script.new()
	root.add_child(main)
	await process_frame
	await process_frame
	main.configure_tournament(false)
	main.configure_tournament_opponents(PackedStringArray())
	main._start_new(MangqiMatchSession.AiLevel.MID, MangqiMatchSession.Mode.PVAI)
	await process_frame
	await process_frame
	if main._name_right == null or str(main._name_right.text) != "電腦":
		_fail("non-tournament name should be 電腦, got '%s'" % (main._name_right.text if main._name_right else "null"), ok)
	var grok: Texture2D = MangqiClassicHudChrome.load_circular_ai_bust(512)
	if main._avatar_right and grok and main._avatar_right.texture != grok:
		# cache may make identity equal; if both non-null that's the grok path
		if main._avatar_right.texture == null:
			_fail("non-tournament missing grok bust", ok)
	print("OPP_NON_TOURNAMENT_COMPUTER_OK name=", main._name_right.text if main._name_right else "")
	main.queue_free()
	await process_frame
	# Tournament classic uses TSV name, not 電腦.
	var main2 = main_script.new()
	root.add_child(main2)
	await process_frame
	await process_frame
	main2.configure_tournament(true)
	main2.configure_tournament_opponents(PackedStringArray(["學界01"]))
	main2._start_new(MangqiMatchSession.AiLevel.MID, MangqiMatchSession.Mode.PVAI)
	await process_frame
	await process_frame
	if main2.has_method("_refresh"):
		main2._refresh()
	await process_frame
	var want := MangqiTournamentOpponents.display_name("學界01")
	if main2._name_right == null or str(main2._name_right.text) != want:
		_fail("tournament name should be %s got '%s'" % [want, main2._name_right.text if main2._name_right else "null"], ok)
	if "電腦" in str(main2._name_right.text if main2._name_right else "") or "Grok" in str(main2._name_right.text if main2._name_right else ""):
		_fail("tournament leaked computer/engine label", ok)
	print("OPP_TOURNAMENT_CLASSIC_OK name=", main2._name_right.text if main2._name_right else "")
	main2.queue_free()
	await process_frame
	# Four tournament seats 1+3
	var four_script: Script = load("res://scripts/ui/four_main_ui.gd")
	var four = four_script.new()
	root.add_child(four)
	await process_frame
	await process_frame
	four.configure_tournament(true)
	four.configure_tournament_opponents(PackedStringArray(["國際01", "國際10"]))
	if four.has_method("configure_empty_seats_are_ai"):
		four.configure_empty_seats_are_ai(false)
	if four.has_method("configure_seats"):
		four.configure_seats(["", "", "", ""])
	if four.has_method("start_configured_match"):
		four.start_configured_match(four.session.AiLevel.MID if four.session else 1, 0, "", [0, 1, 2, 3])
	four.configure_tournament_opponents(PackedStringArray(["國際01", "國際10"]))
	if four.has_method("_apply_seat_chrome"):
		for s in range(4):
			four._apply_seat_chrome(s)
	if four.has_method("_refresh_open_line"):
		four._refresh_open_line()
	await process_frame
	await process_frame
	var n0: String = str(four._seat_names[0].text) if four._seat_names.size() > 0 and four._seat_names[0] else ""
	var n1: String = str(four._seat_names[1].text) if four._seat_names.size() > 1 and four._seat_names[1] else ""
	var n2: String = str(four._seat_names[2].text) if four._seat_names.size() > 2 and four._seat_names[2] else ""
	var n3: String = str(four._seat_names[3].text) if four._seat_names.size() > 3 and four._seat_names[3] else ""
	if "你｜" in n0 or "你｜" in n2 or n0 == "" or n2 == "" or n0 == "電腦" or n2 == "電腦":
		_fail("seats 0/2 should be character name only, got %s / %s" % [n0, n2], ok)
	if n1 != "Sophie" or n3 != "小川颯":
		_fail("seats 1/3 expected display_name shorts, got '%s' / '%s'" % [n1, n3], ok)
	var open: String = four._open_line.text if four._open_line else ""
	if "對兩席電腦" in open or "Sophie" not in open or "小川颯" not in open or "Sophie Brennan" in open:
		_fail("four open sentence bad: %s" % open, ok)
	print("OPP_FOUR_SEATS_OK ", n0, "|", n1, "|", n2, "|", n3, " open=", open)
	four.queue_free()
