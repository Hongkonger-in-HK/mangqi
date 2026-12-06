## Smoke: chase-3 warnings + draw offer (Unity Phase-1 aligned).
extends SceneTree

func _init() -> void:
	var ok := true
	ok = _test_draw_offer() and ok
	ok = _test_chase_manual() and ok
	ok = _test_force_draw_via_rules() and ok
	ok = _test_pvp_dual_login_elo() and ok
	if ok:
		print("CHASE_DRAW_SMOKE_OK")
	else:
		print("CHASE_DRAW_SMOKE_FAIL")
	quit(0 if ok else 1)

func _test_draw_offer() -> bool:
	var d := MangqiDrawOffer.new()
	for i in 39:
		d.on_move(false)
	if d.can_offer_draw() or d.condition_met_count != 0:
		push_error("FAIL: should not offer before 40")
		return false
	d.on_move(false)  # 40th
	if not d.can_offer_draw() or d.condition_met_count != 1:
		push_error("FAIL: first condition at 40 got met=%d can=%s" % [d.condition_met_count, d.can_offer_draw()])
		return false
	d.on_reject()
	if d.non_capture_move_count != 0 or d.condition_met_count != 1:
		push_error("FAIL: reject should reset streak keep met count")
		return false
	# Reach condition 2nd and 3rd time
	for _t in 2:
		for i in 40:
			d.on_move(false)
		d.on_reject()
	# After 3rd met, should force draw (reject after 3rd still leaves should_force)
	# Actually: loop above does 2 more mets → total 3, then reject each time.
	# After 3rd on_move batch, condition_met_count=3 → should_force before reject.
	# Reconstruct cleanly:
	d = MangqiDrawOffer.new()
	for round_i in 3:
		for i in 40:
			d.on_move(false)
		if round_i < 2:
			if not d.can_offer_draw():
				push_error("FAIL: should can offer on met %d" % (round_i + 1))
				return false
			d.on_reject()
	if not d.should_force_draw() or d.condition_met_count != 3:
		push_error("FAIL: force draw after 3 mets got met=%d force=%s" % [d.condition_met_count, d.should_force_draw()])
		return false
	# Capture resets streak
	d = MangqiDrawOffer.new()
	for i in 20:
		d.on_move(false)
	d.on_move(true)
	if d.non_capture_move_count != 0:
		push_error("FAIL: capture should reset non-capture count")
		return false
	return true

func _test_chase_manual() -> bool:
	# 新長捉啟用：三次 warn → 長捉落敗
	if MangqiChaseDelay.CHASE_WARNINGS_PAUSED:
		push_error("FAIL: CHASE_WARNINGS_PAUSED should be false")
		return false
	var rules := MangqiMatchRules.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	rules.start_new_match(rng)
	rules.colors_assigned = true
	rules.first_mover_color = MangqiPiece.ColorSide.RED
	rules.side_to_move = MangqiPiece.ColorSide.RED
	rules.warn_chase_delay(MangqiPiece.ColorSide.RED)
	rules.warn_chase_delay(MangqiPiece.ColorSide.RED)
	if rules.chase_delay.warning_count != 2 or rules.get_outcome() != MangqiWinCondition.Outcome.NONE:
		push_error("FAIL: after 2 warns count=%d outcome=%d" % [rules.chase_delay.warning_count, rules.get_outcome()])
		return false
	rules.warn_chase_delay(MangqiPiece.ColorSide.RED)
	if rules.chase_delay.warning_count != 3:
		push_error("FAIL: third warn count=%d" % rules.chase_delay.warning_count)
		return false
	if rules.get_outcome() != MangqiWinCondition.Outcome.BLACK_WIN or not rules.lost_by_chase:
		push_error("FAIL: third should lose by chase")
		return false
	var session := MangqiMatchSession.new()
	session.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	session.rules.lost_by_chase = true
	session.rules._forced_outcome = MangqiWinCondition.Outcome.BLACK_WIN
	# human defaults red → lost
	if session.outcome_text() != "長捉落敗":
		push_error("FAIL: outcome_text should be 長捉落敗 got %s" % session.outcome_text())
		return false
	print("CHASE_MANUAL_LOSS_OK")
	return true

func _test_force_draw_via_rules() -> bool:
	var rules := MangqiMatchRules.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	rules.start_new_match(rng)
	# Simulate 3×40 non-capture via draw_offer directly then accept
	for _r in 3:
		for i in 40:
			rules.draw_offer.on_move(false)
		if rules.draw_offer.condition_met_count < 3:
			rules.draw_offer.on_reject()
	if not rules.draw_offer.should_force_draw():
		push_error("FAIL: rules draw should force")
		return false
	if rules.get_outcome() != MangqiWinCondition.Outcome.DRAW:
		push_error("FAIL: get_outcome should be DRAW when force")
		return false
	return true

func _test_pvp_dual_login_elo() -> bool:
	var path := ProjectSettings.globalize_path("res://Data/accounts_pvp_smoke.json")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var svc := MangqiAccountService.new(path)
	if not svc.register("Alice", "pwA"):
		push_error("FAIL: register Alice")
		return false
	svc.logout()
	if not svc.register("Bob", "pwB"):
		push_error("FAIL: register Bob")
		return false
	# Current = Bob; verify Alice without swapping
	if not svc.try_verify_credentials("Alice", "pwA"):
		push_error("FAIL: verify Alice")
		return false
	if str(svc.current_player["username"]) != "Bob":
		push_error("FAIL: CurrentPlayer should stay Bob")
		return false
	svc.logout()
	svc.login("Alice", "pwA")
	var session := MangqiMatchSession.new()
	session.red_display_name = "Alice"
	session.black_display_name = "Bob"
	session.player_a_username = "Alice"
	session.player_b_username = "Bob"
	session.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVP)
	session.configure_ratings(1000, 1000)
	session.rules.resign(MangqiPiece.ColorSide.RED)  # Bob wins
	session._settle_elo_if_needed()
	var ot := session.outcome_text()
	if ot.find("Bob") < 0:
		push_error("FAIL: overlay text should name Bob got %s" % ot)
		return false
	if session.winner_display_name() != "Bob":
		push_error("FAIL: winner_display_name Bob got %s" % session.winner_display_name())
		return false
	if session.new_rating_red == null or session.new_rating_black == null:
		push_error("FAIL: both ratings must settle")
		return false
	svc.apply_settlement_for_current_player(session.new_rating_red)
	svc.update_rating("Bob", int(session.new_rating_black))
	svc.logout()
	svc.login("Alice", "pwA")
	var ar := int(svc.current_player["rating"])
	svc.logout()
	svc.login("Bob", "pwB")
	var br := int(svc.current_player["rating"])
	if ar == 1000 and br == 1000:
		push_error("FAIL: ratings should change after PvP")
		return false
	if ar >= 1000 or br <= 1000:
		# Alice lost → rating down; Bob won → rating up (equal start)
		push_error("FAIL: Alice should drop Bob rise got A=%d B=%d" % [ar, br])
		return false
	# Reject default 對手
	if session.black_display_name == "對手":
		push_error("FAIL: black should not be 對手")
		return false
	DirAccess.remove_absolute(path)
	return true
