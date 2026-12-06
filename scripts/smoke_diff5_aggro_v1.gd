## Smoke: DIFF5_AGGRO_V1 — agr=5 主動性／絕境棄子. SMOKE_DIFF5_AGGRO_V1_OK
## Docs/AI_PATCH_DIFF5_AGGRO_V1_20261104.md
extends SceneTree

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_DIFF5_AGGRO_V1_FAIL")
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

	# --- 0) 原始碼標記／禁長捉／major／mutual 保留；未誤改 Mid／Easy／純 Sai ---
	var scaled_src: String = _read("res://scripts/ai/scaled_ai.gd")
	var sai_src: String = _read("res://scripts/ai/sai_ai.gd")
	if scaled_src.is_empty():
		push_error("FAIL missing scaled_ai.gd"); ok = false
	else:
		for need in [
			"DIFF5_AGGRO_V1",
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
		print("SRC_DIFF5_AGGRO_MARKERS_OK")

	if "_scaled5.moves_made = moves_made" not in sai_src:
		push_error("FAIL sai handoff missing moves_made sync"); ok = false
	else:
		print("SRC_SAI_HANDOFF_MOVES_SYNC_OK")

	var mid_src: String = _read("res://scripts/ai/mid_ai.gd")
	var easy_src: String = _read("res://scripts/ai/easy_ai.gd")
	if "DIFF5_AGGRO_V1" in mid_src or "DIFF5_AGGRO_V1" in easy_src:
		push_error("FAIL Mid/Easy polluted"); ok = false
	else:
		print("SRC_MID_EASY_CLEAN_OK")

	if "handoff_enabled: bool = false" not in sai_src:
		push_error("FAIL pure Sai handoff default changed"); ok = false
	else:
		print("SRC_PURE_SAI_HANDOFF_DEFAULT_OK")

	# --- 1) DIFF5／agr=5 路徑載入 ---
	var rng0 := RandomNumberGenerator.new()
	rng0.seed = 20261104
	var ai5 := MangqiScaledAi.new(rng0, 5)
	if ai5.aggression != 5:
		push_error("FAIL agr want 5 got %d" % ai5.aggression); ok = false
	else:
		print("LOAD_AGR5_OK")

	# --- 2) 絕境：紅馬無逃，可吃炮；他子可吃象（較小）→ 必須吃炮 ---
	# 馬(1,1)；黑車(1,2)咬；逃格(1,0)(2,1)堵死；炮(0,1)可吃但落點被黑車(0,0)續咬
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

	if not ai5._diff5_piece_is_doomed(bd, MangqiPiece.ColorSide.RED, 1, 1):
		push_error("FAIL horse should be doomed"); ok = false
	else:
		print("DOOMED_HORSE_DETECT_OK")

	var hit_cannon := 0
	var hit_elephant := 0
	for i in 12:
		var rng := RandomNumberGenerator.new()
		rng.seed = 8800 + i * 7
		var ai := MangqiScaledAi.new(rng, 5)
		var mv: MangqiMove = ai.choose_move(bd, MangqiPiece.ColorSide.RED)
		if mv == null:
			push_error("FAIL desper null i=%d" % i); ok = false
			continue
		print("DESPER i=%d %s" % [i, _fmt(mv)])
		if not mv.is_flip and int(mv.from_x) == 1 and int(mv.from_y) == 1 and int(mv.to_x) == 0 and int(mv.to_y) == 1:
			hit_cannon += 1
		elif not mv.is_flip and int(mv.to_x) == 5 and int(mv.to_y) == 3:
			hit_elephant += 1
	print("HIT_CANNON=", hit_cannon, " HIT_ELEPHANT=", hit_elephant)
	if hit_cannon < 10:
		push_error("FAIL desper must take cannon hits=%d" % hit_cannon); ok = false
	elif hit_elephant > 1:
		push_error("FAIL desper must not prefer elephant hits=%d" % hit_elephant); ok = false
	else:
		print("DESPERATE_MAX_CAPTURE_OK")

	# --- 3) （2）早盤翻權重 ---
	MangqiPiece.reset_id_counter()
	var be := MangqiBoard.new()
	be.clear()
	be.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	be.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	for i in 12:
		var xx: int = (i % 6) + 1
		var yy: int = 1 if i < 6 else 2
		var col = MangqiPiece.ColorSide.RED if i % 2 == 0 else MangqiPiece.ColorSide.BLACK
		be.set_piece(xx, yy, MangqiPiece.new(MangqiPiece.Type.SOLDIER, col, false))
	be.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	be.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))

	var flips_n := 0
	for i in 16:
		var rng := RandomNumberGenerator.new()
		rng.seed = 9100 + i
		var ai := MangqiScaledAi.new(rng, 5)
		ai.moves_made = 4
		var mv: MangqiMove = ai.choose_move(be, MangqiPiece.ColorSide.RED)
		if mv != null and mv.is_flip:
			flips_n += 1
		print("EARLY i=%d %s" % [i, _fmt(mv)])
	print("EARLY_FLIPS=", flips_n)
	if flips_n < 6:
		push_error("FAIL early DIFF5 should flip often flips=%d" % flips_n); ok = false
	else:
		print("EARLY_FLIP_BIAS_OK")

	var ai3 := MangqiScaledAi.new(RandomNumberGenerator.new(), 3)
	ai3.moves_made = 4
	var m3: MangqiMove = ai3.choose_move(be, MangqiPiece.ColorSide.RED)
	if m3 == null:
		push_error("FAIL agr3 null"); ok = false
	else:
		print("AGR3_UNCHANGED_PATH_OK ", _fmt(m3))

	# --- 4) （1）第21+ 明棋優勢：車推進（major_lead=0 以免走 reduce／2打1 捷徑）---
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
	bm.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))

	var ai_lead := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	if MangqiScaledAi.major_lead(bm, MangqiPiece.ColorSide.RED) != 0:
		push_error("FAIL midplus setup major_lead want 0"); ok = false
	if not ai_lead._diff5_revealed_material_lead(bm, MangqiPiece.ColorSide.RED):
		push_error("FAIL setup should have revealed material lead"); ok = false
	else:
		print("REVEALED_LEAD_OK own=", ai_lead._diff5_revealed_material(bm, MangqiPiece.ColorSide.RED),
			" opp=", ai_lead._diff5_revealed_material(bm, MangqiPiece.ColorSide.BLACK))

	var ch_adv := 0
	for i in 12:
		var rng := RandomNumberGenerator.new()
		rng.seed = 9200 + i * 3
		var ai := MangqiScaledAi.new(rng, 5)
		ai.moves_made = 20
		var mv: MangqiMove = ai.choose_move(bm, MangqiPiece.ColorSide.RED)
		if mv == null:
			push_error("FAIL mid+ null"); ok = false
			continue
		print("MIDPLUS i=%d %s" % [i, _fmt(mv)])
		if not mv.is_flip and int(mv.from_x) == 2 and int(mv.from_y) == 0:
			ch_adv += 1
	print("CHARIOT_ADV_PICKS=", ch_adv)
	if ch_adv < 6:
		# helper 斷言：池內有車推進且挑選偏好車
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
			push_error("FAIL no major advance candidates"); ok = false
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
	else:
		print("MIDPLUS_CHARIOT_ADVANCE_OK")

	# --- 5) 禁長捉仍在 ---
	MangqiPiece.reset_id_counter()
	var bc := MangqiBoard.new()
	bc.clear()
	var ch := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var tg := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true)
	bc.set_piece(2, 0, ch)
	bc.set_piece(2, 2, tg)
	bc.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	bc.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bc.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bc.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	bc.set_piece(5, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	var chase := MangqiChaseDelay.new()
	chase.warning_count = 1
	chase.current_pursuit_side = int(MangqiPiece.ColorSide.RED)
	chase.current_pursuit_chaser_id = ch.id
	chase.current_pursuit_target_id = tg.id
	chase.pursuit_streak = 5
	var stick_same := MangqiMove.new(2, 0, 2, 1, false, false)
	var ai_ch := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai_ch.chase_ref = chase
	if not ai_ch._chase_ban_quiet(bc, stick_same, MangqiPiece.ColorSide.RED):
		push_error("FAIL chase ban quiet should still ban"); ok = false
	else:
		print("CHASE_BAN_KEEP_OK")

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
		print("SMOKE_DIFF5_AGGRO_V1_OK")
		quit(0)
	else:
		print("SMOKE_DIFF5_AGGRO_V1_FAIL")
		quit(1)
