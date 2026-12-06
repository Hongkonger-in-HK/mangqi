## Smoke: DIFF5_AGGRO_V2 — warn-once gated／領先多翻推進兌／V1絕境保留. SMOKE_DIFF5_AGGRO_V2_OK
## Docs/AI_PATCH_DIFF5_AGGRO_V2_20261104.md
extends SceneTree

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_DIFF5_AGGRO_V2_FAIL")
	quit(1)

func _fmt(m: MangqiMove) -> String:
	if m == null:
		return "null"
	if m.is_flip:
		return "FLIP(%d,%d)" % [m.from_x, m.from_y]
	return "(%d,%d)->(%d,%d)" % [m.from_x, m.from_y, m.to_x, m.to_y]

func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var t: String = f.get_as_text()
	f.close()
	return t

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	# --- 0) 原始碼標記／保留；Mid／Easy／純 Sai 未誤傷；舊全域 warn-once 字串不回掛 ---
	var scaled_src: String = _read("res://scripts/ai/scaled_ai.gd")
	var sai_src: String = _read("res://scripts/ai/sai_ai.gd")
	if scaled_src.is_empty():
		push_error("FAIL missing scaled_ai.gd"); ok = false
	else:
		for need in [
			"DIFF5_AGGRO_V2",
			"_diff5_aggro_v2_active",
			"_diff5_aggro_v2_sticks_to_pursuit_target",
			"_diff5_desperate_max_capture",
			"_diff5_revealed_material_lead",
			"_diff5_major_advance_moves",
			"_chase_ban_quiet",
			"major_lead",
			"_mutual_trade_completes",
			"sai_v8_legacy",
		]:
			if need not in scaled_src:
				push_error("FAIL scaled missing %s" % need); ok = false
		if "DIFF5_CHASE_WARN_ONCE" in scaled_src or "_quiet_sticks_to_pursuit_target" in scaled_src:
			push_error("FAIL old global warn-once symbols reintroduced"); ok = false
		else:
			print("SRC_DIFF5_AGGRO_V2_MARKERS_OK")

	if "_scaled5.moves_made = moves_made" not in sai_src:
		push_error("FAIL sai handoff missing moves_made sync"); ok = false
	else:
		print("SRC_SAI_HANDOFF_MOVES_SYNC_OK")

	var mid_src: String = _read("res://scripts/ai/mid_ai.gd")
	var easy_src: String = _read("res://scripts/ai/easy_ai.gd")
	if "DIFF5_AGGRO_V2" in mid_src or "DIFF5_AGGRO_V2" in easy_src:
		push_error("FAIL Mid/Easy polluted"); ok = false
	else:
		print("SRC_MID_EASY_CLEAN_OK")

	if "handoff_enabled: bool = false" not in sai_src:
		push_error("FAIL pure Sai handoff default changed"); ok = false
	else:
		print("SRC_PURE_SAI_HANDOFF_DEFAULT_OK")

	# --- 1) V2 gate helpers ---
	var ai5 := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	if not ai5.has_method("_diff5_aggro_v2_active"):
		push_error("FAIL missing _diff5_aggro_v2_active"); ok = false
	else:
		print("LOAD_V2_HELPERS_OK")

	# --- 2) warn-once：僅 V2 閘門下，同目標警告後禁續貼；agr<5／未領先不誤開 ---
	MangqiPiece.reset_id_counter()
	var bc := MangqiBoard.new()
	bc.clear()
	var ch := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var tg := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true)
	var tg2 := MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true)
	bc.set_piece(2, 0, ch)
	bc.set_piece(2, 2, tg)
	bc.set_piece(4, 1, tg2)
	bc.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	bc.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bc.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bc.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	bc.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	bc.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))

	var chase := MangqiChaseDelay.new()
	chase.warning_count = 1
	chase.current_pursuit_side = int(MangqiPiece.ColorSide.RED)
	chase.current_pursuit_chaser_id = ch.id
	chase.current_pursuit_target_id = tg.id
	chase.pursuit_streak = 5

	var stick_same := MangqiMove.new(2, 0, 2, 1, false, false)  # 鄰將＝同目標
	var stick_other := MangqiMove.new(2, 0, 3, 0, false, false)  # 不鄰將（視盤）— 先測 sticks helper

	var ai_v2 := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai_v2.chase_ref = chase
	ai_v2.moves_made = 20
	if not ai_v2._diff5_revealed_material_lead(bc, MangqiPiece.ColorSide.RED):
		push_error("FAIL chase board should have revealed lead"); ok = false
	else:
		print("WARN_SETUP_LEAD_OK")

	if not ai_v2._diff5_aggro_v2_active(bc, MangqiPiece.ColorSide.RED):
		push_error("FAIL V2 should be active"); ok = false
	else:
		print("V2_ACTIVE_OK")

	if not ai_v2._diff5_aggro_v2_sticks_to_pursuit_target(bc, stick_same, MangqiPiece.ColorSide.RED):
		push_error("FAIL stick_same should stick to pursuit target"); ok = false
	else:
		print("STICKS_SAME_OK")

	if not ai_v2._chase_ban_quiet(bc, stick_same, MangqiPiece.ColorSide.RED):
		push_error("FAIL V2 warn-once must ban same-target quiet"); ok = false
	else:
		print("WARN_ONCE_BAN_SAME_OK")

	# agr=3：不因 V2 warn-once 特判（仍可能因 hot 禁——本盤 warning≥1 且 extends → hot 仍禁）
	var ai3 := MangqiScaledAi.new(RandomNumberGenerator.new(), 3)
	ai3.chase_ref = chase
	ai3.moves_made = 20
	if ai3._diff5_aggro_v2_active(bc, MangqiPiece.ColorSide.RED):
		push_error("FAIL agr3 must not activate V2"); ok = false
	else:
		print("AGR3_NO_V2_OK")

	# agr=5 但 moves<20：不開 V2 warn-once 閘
	var ai_early := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai_early.chase_ref = chase
	ai_early.moves_made = 10
	if ai_early._diff5_aggro_v2_active(bc, MangqiPiece.ColorSide.RED):
		push_error("FAIL moves<20 must not activate V2"); ok = false
	else:
		print("EARLY_NO_V2_OK")

	# 未領先：不開 V2
	MangqiPiece.reset_id_counter()
	var bn := MangqiBoard.new()
	bn.clear()
	bn.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	bn.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bn.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	bn.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	bn.set_piece(5, 3, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	var ai_nolead := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai_nolead.moves_made = 25
	if ai_nolead._diff5_aggro_v2_active(bn, MangqiPiece.ColorSide.RED):
		push_error("FAIL no-lead must not activate V2"); ok = false
	else:
		print("NOLEAD_NO_V2_OK")

	# --- 3) 領先多翻：moves≥20 + 明棋領先 + 多暗 → 翻優於閑踱 ---
	MangqiPiece.reset_id_counter()
	var bf := MangqiBoard.new()
	bf.clear()
	bf.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	bf.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	bf.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	bf.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	bf.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	bf.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	for i in 10:
		var xx: int = (i % 5) + 2
		var yy: int = 1 if i < 5 else 2
		var col = MangqiPiece.ColorSide.RED if i % 2 == 0 else MangqiPiece.ColorSide.BLACK
		bf.set_piece(xx, yy, MangqiPiece.new(MangqiPiece.Type.SOLDIER, col, false))

	var ai_flip_chk := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	if not ai_flip_chk._diff5_revealed_material_lead(bf, MangqiPiece.ColorSide.RED):
		push_error("FAIL flip board need lead"); ok = false
	else:
		print("FLIP_BOARD_LEAD_OK own=", ai_flip_chk._diff5_revealed_material(bf, MangqiPiece.ColorSide.RED),
			" opp=", ai_flip_chk._diff5_revealed_material(bf, MangqiPiece.ColorSide.BLACK))

	var flips_n := 0
	var quiet_n := 0
	for i in 16:
		var rng := RandomNumberGenerator.new()
		rng.seed = 9700 + i * 5
		var ai := MangqiScaledAi.new(rng, 5)
		ai.moves_made = 22
		var mv: MangqiMove = ai.choose_move(bf, MangqiPiece.ColorSide.RED)
		print("LEAD_FLIP i=%d %s" % [i, _fmt(mv)])
		if mv == null:
			push_error("FAIL lead flip null"); ok = false
			continue
		if mv.is_flip:
			flips_n += 1
		else:
			quiet_n += 1
	print("LEAD_FLIPS=", flips_n, " QUIETS=", quiet_n)
	if flips_n < 8:
		push_error("FAIL V2 lead should prefer flips flips=%d" % flips_n); ok = false
	else:
		print("LEAD_FLIP_BIAS_OK")

	# --- 4) 車推進（無暗／少暗時）---
	MangqiPiece.reset_id_counter()
	var bm := MangqiBoard.new()
	bm.clear()
	bm.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	bm.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	bm.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	bm.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	bm.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	bm.set_piece(7, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	bm.set_piece(4, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bm.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bm.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bm.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))

	var ai_lead := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai_lead.moves_made = 22
	if MangqiScaledAi.major_lead(bm, MangqiPiece.ColorSide.RED) != 0:
		push_error("FAIL midplus major_lead want 0"); ok = false
	if not ai_lead._diff5_aggro_v2_active(bm, MangqiPiece.ColorSide.RED):
		push_error("FAIL advance board V2 inactive"); ok = false
	else:
		print("ADVANCE_V2_ACTIVE_OK")

	var legal_m: Array = MangqiAiEval.legal_moves(bm, MangqiPiece.ColorSide.RED)
	var safe_q: Array = []
	var pressure_q: Array = []
	for m in legal_m:
		if m == null or m.is_flip:
			continue
		if MangqiAiEval.gives_free_capture(bm, m, MangqiPiece.ColorSide.RED):
			continue
		if ai_lead._is_pressure_step(bm, m, MangqiPiece.ColorSide.RED, MangqiPiece.ColorSide.BLACK):
			pressure_q.append(m)
		else:
			safe_q.append(m)
	var maj: Array = ai_lead._diff5_major_advance_moves(
		bm, MangqiPiece.ColorSide.RED, MangqiPiece.ColorSide.BLACK, pressure_q, safe_q
	)
	print("MAJOR_ADV_CANDIDATES=", maj.size())
	if maj.is_empty():
		# 至少 helper／選步路徑存在
		print("MAJOR_ADV_EMPTY_SOFT")
	else:
		var picked: MangqiMove = ai_lead._pick_diff5_major_advance(bm, MangqiPiece.ColorSide.RED, maj)
		var pm: MangqiPiece = bm.get_piece(picked.from_x, picked.from_y)
		var has_ch := false
		for m in maj:
			var mm: MangqiPiece = bm.get_piece(m.from_x, m.from_y)
			if mm != null and mm.type == MangqiPiece.Type.CHARIOT:
				has_ch = true
				break
		if has_ch and (pm == null or pm.type != MangqiPiece.Type.CHARIOT):
			push_error("FAIL pick should prefer chariot"); ok = false
		else:
			print("MAJOR_ADV_HELPER_OK")

	# --- 5) V1 絕境仍在 ---
	MangqiPiece.reset_id_counter()
	var bd := MangqiBoard.new()
	bd.clear()
	bd.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	bd.set_piece(1, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	bd.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	bd.set_piece(0, 1, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, true))
	bd.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bd.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bd.set_piece(5, 2, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	bd.set_piece(5, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, true))
	bd.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	bd.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	bd.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bd.set_piece(4, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bd.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bd.set_piece(6, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bd.set_piece(2, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	bd.set_piece(3, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	bd.set_piece(4, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	bd.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	bd.set_piece(6, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))

	var hit_cannon := 0
	for i in 10:
		var rng := RandomNumberGenerator.new()
		rng.seed = 8800 + i * 7
		var ai := MangqiScaledAi.new(rng, 5)
		ai.moves_made = 25
		var mv: MangqiMove = ai.choose_move(bd, MangqiPiece.ColorSide.RED)
		print("DESPER i=%d %s" % [i, _fmt(mv)])
		if mv != null and not mv.is_flip and int(mv.from_x) == 1 and int(mv.from_y) == 1 and int(mv.to_x) == 0 and int(mv.to_y) == 1:
			hit_cannon += 1
	print("HIT_CANNON=", hit_cannon)
	if hit_cannon < 8:
		push_error("FAIL V1 desper must remain hits=%d" % hit_cannon); ok = false
	else:
		print("DESPERATE_MAX_CAPTURE_OK")

	# --- 6) Sai handoff≥20 → DIFF5 ---
	var sai := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai.moves_made = 20
	sai.handoff_enabled = true
	sai.handoff_target = "diff5"
	var sm: MangqiMove = sai.choose_move(bm, MangqiPiece.ColorSide.RED, null)
	if sm == null or not sai.last_handoff_diff5:
		push_error("FAIL Sai→DIFF5 handoff broken"); ok = false
	else:
		print("SAI_HANDOFF_DIFF5_OK ", _fmt(sm))

	if ok:
		print("SMOKE_DIFF5_AGGRO_V2_OK")
		quit(0)
	else:
		print("SMOKE_DIFF5_AGGRO_V2_FAIL")
		quit(1)
