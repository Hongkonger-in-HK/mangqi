## Smoke: Grok(Mid) after endgame_progress revert — Docs/GROK_REVERT_CONSERVATIVE_20261101.md
## Tags: SMOKE_GROK_PROGRESS_OK（=保守不強制進度逼兌） SMOKE_GROK_SAFE_EARLY_OK
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	# --- SMOKE_GROK_PROGRESS_OK：殘局領先＋有「小虧逼兌」可走 → 回滾後不得強制吃 ---
	# 盤：紅6／黑4、無暗；紅馬(3,2)可吃黑士(3,1)，黑車(4,1)護士 → net≈-24 free。
	# 舊進度層（opp<=4／lead>=2 且 net>=-40）會逼兌；保守稿應走安靜／保子，不吃。
	MangqiPiece.reset_id_counter()
	var b := MangqiBoard.new()
	b.clear()
	b.set_piece(2, 2, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b.set_piece(3, 2, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	b.set_piece(5, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b.set_piece(1, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	b.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	b.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(6, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))

	var dark: int = MangqiAiEval.count_dark(b)
	if dark != 0:
		push_error("FAIL progress setup dark=%d" % dark); ok = false
	if b.count_pieces(MangqiPiece.ColorSide.RED) != 6 or b.count_pieces(MangqiPiece.ColorSide.BLACK) != 4:
		push_error("FAIL piece counts"); ok = false

	var legal: Array = MangqiAiEval.legal_moves(b, MangqiPiece.ColorSide.RED)
	var has_hxA := false
	var hx_net := 0
	for lm in legal:
		if lm == null or lm.is_flip:
			continue
		if lm.from_x == 3 and lm.from_y == 2 and lm.to_x == 3 and lm.to_y == 1:
			has_hxA = true
			hx_net = MangqiAiEval.net_trade(b, lm, MangqiPiece.ColorSide.RED)
	if not has_hxA:
		push_error("FAIL setup: expected horse-x-advisor legal"); ok = false
	elif hx_net >= 0:
		push_error("FAIL setup: expected losing/equalish trade net=%d" % hx_net); ok = false

	var forced_caps := 0
	var non_caps := 0
	for _i in 20:
		var mid_i := MangqiMidAi.new(RandomNumberGenerator.new())
		mid_i.moves_made = 40
		var mv: MangqiMove = mid_i.choose_move(b, MangqiPiece.ColorSide.RED)
		if mv == null:
			push_error("FAIL progress null"); ok = false
			break
		if not mv.is_flip and (mv.is_capture or MangqiAiEval.capture_gain(b, mv) > 0):
			forced_caps += 1
		else:
			non_caps += 1
	# 回滾期望：幾乎不吃該小虧逼兌（進度層已關）
	if forced_caps > 2:
		push_error("FAIL progress revert: still forcing trades caps=%d/20" % forced_caps)
		ok = false
	else:
		print("SMOKE_GROK_PROGRESS_OK no_forced_progress_trade caps=%d non_caps=%d" % [forced_caps, non_caps])

	# --- SMOKE_GROK_SAFE_EARLY_OK：開局多暗 → 偏翻／佈局 ---
	MangqiPiece.reset_id_counter()
	var early := MangqiBoard.new()
	early.clear()
	var types_r := [
		MangqiPiece.Type.GENERAL, MangqiPiece.Type.CHARIOT, MangqiPiece.Type.CHARIOT,
		MangqiPiece.Type.HORSE, MangqiPiece.Type.HORSE, MangqiPiece.Type.CANNON,
		MangqiPiece.Type.CANNON, MangqiPiece.Type.ADVISOR, MangqiPiece.Type.ADVISOR,
		MangqiPiece.Type.ELEPHANT, MangqiPiece.Type.ELEPHANT,
		MangqiPiece.Type.SOLDIER, MangqiPiece.Type.SOLDIER, MangqiPiece.Type.SOLDIER,
		MangqiPiece.Type.SOLDIER, MangqiPiece.Type.SOLDIER,
	]
	var types_b := types_r.duplicate()
	var i := 0
	for y in 4:
		for x in 8:
			if i < 16:
				early.set_piece(x, y, MangqiPiece.new(types_r[i], MangqiPiece.ColorSide.RED, false))
			else:
				early.set_piece(x, y, MangqiPiece.new(types_b[i - 16], MangqiPiece.ColorSide.BLACK, false))
			i += 1
	var dark_e: int = MangqiAiEval.count_dark(early)
	if dark_e < 20:
		push_error("FAIL early dark too low %d" % dark_e); ok = false
	var flip_or_quiet := 0
	var big_trade := 0
	for _j in 20:
		var me := MangqiMidAi.new(RandomNumberGenerator.new())
		me.moves_made = 0
		var em: MangqiMove = me.choose_move(early, MangqiPiece.ColorSide.RED)
		if em == null:
			push_error("FAIL early null"); ok = false
			break
		if em.is_flip:
			flip_or_quiet += 1
		elif MangqiAiEval.capture_gain(early, em) > 0:
			big_trade += 1
		else:
			flip_or_quiet += 1
	if flip_or_quiet < 15:
		push_error("FAIL early: expected mostly flip/layout got flip_quiet=%d trades=%d" % [flip_or_quiet, big_trade])
		ok = false
	else:
		print("SMOKE_GROK_SAFE_EARLY_OK flips_quiet=%d" % flip_or_quiet)

	if ok:
		print("SMOKE_GROK_PROGRESS_ALL_OK")
		quit(0)
	else:
		print("SMOKE_GROK_PROGRESS_FAIL")
		quit(1)
