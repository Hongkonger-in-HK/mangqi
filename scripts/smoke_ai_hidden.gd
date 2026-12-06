## Smoke: Mid/Hard avoid suicide; Hidden perfect-info + unlock; Elo 1500.
extends SceneTree

func _init() -> void:
	var ok := true
	# Unlock rules (temporarily free)
	if not MangqiMatchSession.is_hidden_unlocked(1499):
		push_error("FAIL: 1499 should unlock Hidden (free)")
		ok = false
	if not MangqiMatchSession.is_hidden_unlocked(0):
		push_error("FAIL: 0 should unlock Hidden (free)")
		ok = false
	if MangqiEloCalculator.get_ai_virtual_rating(MangqiMatchSession.AiLevel.HIDDEN) != 1500:
		push_error("FAIL: Hidden virtual rating should be 1500")
		ok = false
	if MangqiEloCalculator.get_ai_virtual_rating(MangqiMatchSession.AiLevel.HARD) != 1100:
		push_error("FAIL: Hard virtual rating should be 1100")
		ok = false

	# Mid: suicidal capture of soldier with chariot while hanging to equal+ should be skipped
	# Board: Red 車 at (1,1); Black 卒 at (2,1) guarded by Black 車 at (3,1).
	# Eating 卒 hangs 車 to Black 車 — net negative; Mid should NOT take it if safe alternatives exist.
	var board := MangqiBoard.new()
	board.clear()
	board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(1, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))  # safe quiet neighbor
	# Also a dark piece to flip as alternative
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, false))

	var mid := MangqiMidAi.new(RandomNumberGenerator.new())
	# Force deterministic by re-rolling a few times — Mid should avoid the suicide capture.
	var suicide := MangqiMove.new(1, 1, 2, 1, false, true)
	var took_suicide := 0
	var trials := 12
	for i in trials:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1000 + i
		var ai := MangqiMidAi.new(rng)
		var m: MangqiMove = ai.choose_move(board, MangqiPiece.ColorSide.RED)
		if m != null and m.from_x == 1 and m.from_y == 1 and m.to_x == 2 and m.to_y == 1:
			took_suicide += 1
	if took_suicide > trials / 3:
		push_error("FAIL: Mid too often takes suicidal 車x卒 (%d/%d)" % [took_suicide, trials])
		ok = false
	else:
		print("MID_SUICIDE_AVOID ok took=%d/%d" % [took_suicide, trials])

	# net_trade helper sanity
	var net: int = MangqiAiEval.net_trade(board, suicide, MangqiPiece.ColorSide.RED)
	if net >= 0:
		push_error("FAIL: net_trade for suicidal capture should be negative got %d" % net)
		ok = false

	# Hard: same board — should prefer non-suicide
	var hard_suicide := 0
	for i in trials:
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = 2000 + i
		var hai := MangqiHardAi.new(rng2)
		var hm: MangqiMove = hai.choose_move(board, MangqiPiece.ColorSide.RED)
		if hm != null and hm.from_x == 1 and hm.from_y == 1 and hm.to_x == 2 and hm.to_y == 1:
			hard_suicide += 1
	if hard_suicide > trials / 4:
		push_error("FAIL: Hard too often takes suicidal capture (%d/%d)" % [hard_suicide, trials])
		ok = false
	else:
		print("HARD_SUICIDE_AVOID ok took=%d/%d" % [hard_suicide, trials])

	# Hidden: perfect info prefers flipping enemy that we can later capture
	# Red 車 at (1,1); dark Black 卒 at (2,1); dark own 象 at (0,0).
	var hb := MangqiBoard.new()
	hb.clear()
	hb.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	hb.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false))
	hb.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, false))
	var flip_enemy := 0
	var flip_own := 0
	for i in trials:
		var rng3 := RandomNumberGenerator.new()
		rng3.seed = 3000 + i
		var hid := MangqiHiddenAi.new(rng3)
		var xm: MangqiMove = hid.choose_move(hb, MangqiPiece.ColorSide.RED)
		if xm != null and xm.is_flip and xm.from_x == 2 and xm.from_y == 1:
			flip_enemy += 1
		elif xm != null and xm.is_flip and xm.from_x == 0 and xm.from_y == 0:
			flip_own += 1
	if flip_enemy < flip_own:
		push_error("FAIL: Hidden should prefer flipping known-enemy over own (%d enemy vs %d own)" % [flip_enemy, flip_own])
		ok = false
	else:
		print("HIDDEN_FLIP_PREF ok enemy=%d own=%d" % [flip_enemy, flip_own])

	# Session wires Sai for Hidden (perfect-info class still unit-tested above)
	var session := MangqiMatchSession.new()
	session.start_match(MangqiMatchSession.AiLevel.HIDDEN, MangqiMatchSession.Mode.PVAI)
	if session.ai_level_label() != "隱藏":
		push_error("FAIL: label 隱藏 got %s" % session.ai_level_label())
		ok = false
	if session.black_rating != 1500:
		push_error("FAIL: session black_rating for Hidden should be 1500 got %d" % session.black_rating)
		ok = false
	if session._ai == null or not (session._ai is MangqiSaiAi):
		push_error("FAIL: session HIDDEN should instantiate MangqiSaiAi")
		ok = false
	# First flip still works
	var flips: Array = session.rules.get_legal_moves()
	if flips.is_empty() or not session.try_player_move(flips[0]):
		push_error("FAIL: Hidden session first flip")
		ok = false
	elif not session.needs_ai_move() or not session.request_ai_move():
		push_error("FAIL: Hidden AI move after first flip")
		ok = false
	else:
		print("HIDDEN_SESSION_OK")

	# material_balance_perfect counts dark
	var pb := MangqiBoard.new()
	pb.clear()
	pb.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, false))
	pb.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, false))
	var visible := MangqiAiEval.material_balance(pb, MangqiPiece.ColorSide.RED)
	var perfect := MangqiAiEval.material_balance_perfect(pb, MangqiPiece.ColorSide.RED)
	if visible != 0:
		push_error("FAIL: visible balance of two dark generals should be 0 got %d" % visible)
		ok = false
	if perfect != 0:
		push_error("FAIL: perfect balance equal generals should be 0 got %d" % perfect)
		ok = false
	pb.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	perfect = MangqiAiEval.material_balance_perfect(pb, MangqiPiece.ColorSide.RED)
	if perfect <= 0:
		push_error("FAIL: perfect should count dark 車 positive got %d" % perfect)
		ok = false

	if ok:
		print("SMOKE_AI_HIDDEN_OK")
	else:
		print("SMOKE_AI_HIDDEN_FAIL")
	quit(0 if ok else 1)
