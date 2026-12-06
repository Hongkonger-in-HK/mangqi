extends SceneTree

func _init() -> void:
	var ok := true
	# Expected score sanity: equal ratings → 0.5
	var e := MangqiEloCalculator.expected_score(1000, 1000)
	if abs(e - 0.5) > 0.0001:
		push_error("FAIL: equal expected should be 0.5 got %s" % e)
		ok = false
	# Win vs Easy AI (1400) from 1000, K=24
	# expected = 1/(1+10^((1400-1000)/400)) = 1/11 ≈ 0.0909
	# delta = 24*(1-0.0909) ≈ 21.82 → round 22 → 1022
	var win_easy := MangqiEloCalculator.apply_pvai_level(1000, MangqiMatchSession.AiLevel.EASY, 1.0)
	if win_easy < 1020 or win_easy > 1024:
		push_error("FAIL: win vs easy expected ~1022 got %d" % win_easy)
		ok = false
	# Loss vs Easy
	# delta = 24*(0-0.0909) ≈ -2.18 → round -2 → 998
	var loss_easy := MangqiEloCalculator.apply_pvai_level(1000, MangqiMatchSession.AiLevel.EASY, 0.0)
	if loss_easy > 1000 or loss_easy < 996:
		push_error("FAIL: loss vs easy expected ~998 got %d" % loss_easy)
		ok = false
	# Floor
	var floored := MangqiEloCalculator.apply_result(100, 2000, 0.0, 32)
	if floored != 100:
		push_error("FAIL: floor should clamp to 100 got %d" % floored)
		ok = false
	# Hidden virtual rating (RR V2: 1500)
	var hid_r := MangqiEloCalculator.get_ai_virtual_rating(MangqiMatchSession.AiLevel.HIDDEN)
	if hid_r != MangqiEloCalculator.AI_HIDDEN_RATING or hid_r != 1500:
		push_error("FAIL: Hidden virtual rating expected 1500 got %d" % hid_r)
		ok = false
	# Unlock temporarily free (Jacky 2026-10-31)
	if not MangqiMatchSession.is_hidden_unlocked(1499) or not MangqiMatchSession.is_hidden_unlocked(0):
		push_error("FAIL: Hidden unlock should be free")
		ok = false
	# Session settle on resign
	var path := ProjectSettings.globalize_path("res://Data/accounts_elo_smoke.json")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var svc := MangqiAccountService.new(path)
	assert(svc.register("EloTester", "pw"))
	var session := MangqiMatchSession.new()
	session.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	session.configure_ratings(1000)
	session.resign_human()
	if not session.elo_settled():
		push_error("FAIL: elo should settle on resign")
		ok = false
	if session.new_rating_red == null:
		push_error("FAIL: new_rating_red null")
		ok = false
	else:
		var nr: int = int(session.new_rating_red)
		svc.apply_settlement_for_current_player(nr)
		if int(svc.current_player["rating"]) != nr:
			push_error("FAIL: account rating not updated")
			ok = false
		# Persist / reload
		svc.logout()
		assert(svc.login("EloTester", "pw"))
		if int(svc.current_player["rating"]) != nr:
			push_error("FAIL: rating not persisted got %d want %d" % [int(svc.current_player["rating"]), nr])
			ok = false
	# PvP overlay text
	var pvp := MangqiMatchSession.new()
	pvp.red_display_name = "Alice"
	pvp.black_display_name = "Bob"
	pvp.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVP)
	pvp.configure_ratings(1000, 1000)
	pvp.rules.resign(MangqiPiece.ColorSide.RED)
	pvp._settle_elo_if_needed()
	var ot := pvp.outcome_text()
	if ot.find("Bob") < 0 and ot.find("贏了") < 0:
		# Bob should win when red resigns
		if pvp.winner_display_name() != "Bob":
			push_error("FAIL: PvP winner should be Bob got %s / %s" % [pvp.winner_display_name(), ot])
			ok = false
	if ok:
		print("ELO_SMOKE_OK rating_after_resign=", session.new_rating_red)
	else:
		print("ELO_SMOKE_FAIL")
	DirAccess.remove_absolute(path)
	quit(0 if ok else 1)
