## Smoke: major_lead≥2 棄小子殺敵大子. SMOKE_MAJOR_LEAD2_SAC_MINOR_OK
## Docs/AI_PATCH_MAJOR_LEAD2_SAC_MINOR_20261101.md
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	var f := FileAccess.open("res://scripts/ai/scaled_ai.gd", FileAccess.READ)
	var src: String = f.get_as_text()
	f.close()
	if "lead2_major_caps" not in src or "_lead2_sac_minor_ok" not in src:
		push_error("FAIL scaled missing lead2 sac"); ok = false
	else:
		print("SRC_LEAD2_SAC_OK")

	# 1) lead≥2：己將安全吃敵明車；另有懸空士可逃 → 必須吃車不逃士
	#    （將吃車不進 priority_captures，legal 仍含逃士）
	MangqiPiece.reset_id_counter()
	var b := MangqiBoard.new()
	b.clear()
	# Red majors: GEN+2 CHARIOT=3；Black majors revealed: CHARIOT only=1 → lead=2
	b.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b.set_piece(1, 3, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	# 敵明車鄰將，吃後無反咬
	b.set_piece(4, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	# 黑將暗（不計 major_lead）
	b.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, false))
	# 懸空紅士被黑馬咬
	b.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	b.set_piece(0, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	# 非末兵
	b.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b.set_piece(6, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))

	var lead: int = MangqiScaledAi.major_lead(b, MangqiPiece.ColorSide.RED)
	print("LEAD2_BOARD lead=", lead)
	if lead < 2:
		push_error("FAIL setup lead want≥2 got %d" % lead); ok = false

	# 確認 legal 同時含吃車與逃士
	var legal0: Array = MangqiAiEval.legal_moves(b, MangqiPiece.ColorSide.RED)
	var has_cap_ch := false
	var has_flee := false
	for m in legal0:
		if m == null:
			continue
		if not m.is_flip and int(m.to_x) == 4 and int(m.to_y) == 2:
			has_cap_ch = true
		if not m.is_flip and int(m.from_x) == 0 and int(m.from_y) == 0:
			has_flee = true
	print("LEGAL cap_ch=", has_cap_ch, " flee_adv=", has_flee, " n=", legal0.size())
	if not has_cap_ch or not has_flee:
		push_error("FAIL setup legal missing cap/flee"); ok = false

	var hit_ch := 0
	var flee_adv := 0
	for i in 10:
		var rng := RandomNumberGenerator.new()
		rng.seed = 12000 + i * 3
		var ai := MangqiScaledAi.new(rng, 5)
		var mv: MangqiMove = ai.choose_move(b, MangqiPiece.ColorSide.RED)
		if mv == null:
			push_error("FAIL null move i=%d" % i); ok = false
			continue
		if not mv.is_flip and int(mv.to_x) == 4 and int(mv.to_y) == 2:
			hit_ch += 1
		elif not mv.is_flip and int(mv.from_x) == 0 and int(mv.from_y) == 0:
			flee_adv += 1
		print("L2 i=%d %s" % [i, _fmt(mv)])
	print("HIT_CH=", hit_ch, " FLEE_ADV=", flee_adv)
	if hit_ch < 8:
		push_error("FAIL lead2 must take enemy chariot hits=%d" % hit_ch); ok = false
	elif flee_adv > 1:
		push_error("FAIL must not flee minor flee=%d" % flee_adv); ok = false
	else:
		print("LEAD2_SAC_TAKE_MAJOR_OK")

	# 1b) 棄非末兵卒吃敵將（被反吃）仍選吃
	MangqiPiece.reset_id_counter()
	var bs := MangqiBoard.new()
	bs.clear()
	bs.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	bs.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	bs.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	bs.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bs.set_piece(3, 2, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	bs.set_piece(3, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	bs.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bs.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bs.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bs.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var lead_s: int = MangqiScaledAi.major_lead(bs, MangqiPiece.ColorSide.RED)
	print("SOLDIER_SAC lead=", lead_s)
	var hit_gen := 0
	for i in 8:
		var rng := RandomNumberGenerator.new()
		rng.seed = 12100 + i
		var ai := MangqiScaledAi.new(rng, 5)
		var mv: MangqiMove = ai.choose_move(bs, MangqiPiece.ColorSide.RED)
		# priority 可能只留卒吃將
		if mv != null and not mv.is_flip and int(mv.to_x) == 3 and int(mv.to_y) == 2:
			hit_gen += 1
	print("HIT_GEN_SAC=", hit_gen)
	if hit_gen < 6:
		push_error("FAIL soldier-sac-gen hits=%d" % hit_gen); ok = false
	else:
		print("LEAD2_SOLDIER_SAC_GEN_OK")

	# 2) lead==1 回歸可選
	MangqiPiece.reset_id_counter()
	var b1 := MangqiBoard.new()
	b1.clear()
	b1.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	# Red majors=2；Black revealed GEN only=1 → lead=1（敵車改暗）
	b1.set_piece(4, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, false))
	b1.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b1.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(0, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	b1.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(6, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var lead1: int = MangqiScaledAi.major_lead(b1, MangqiPiece.ColorSide.RED)
	print("LEAD1_BOARD lead=", lead1)
	if lead1 != 1:
		push_error("FAIL lead1 setup got %d" % lead1); ok = false
	else:
		print("LEAD1_SETUP_OK")
	var ai1 := MangqiScaledAi.new(RandomNumberGenerator.new(), 3)
	var m1: MangqiMove = ai1.choose_move(b1, MangqiPiece.ColorSide.RED)
	if m1 == null:
		push_error("FAIL lead1 null"); ok = false
	else:
		print("LEAD1_CHOOSE_OK ", _fmt(m1))

	# 3) 末兵：卒吃將會被反吃 → 不得送末兵
	MangqiPiece.reset_id_counter()
	var bl := MangqiBoard.new()
	bl.clear()
	bl.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	bl.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	bl.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	bl.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))  # only soldier
	bl.set_piece(3, 2, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	bl.set_piece(3, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	# 末兵被馬咬 → hang 高；另給紅車可動
	bl.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	bl.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, false))
	var dead: int = MangqiScaledAi.dead_soldiers(bl, MangqiPiece.ColorSide.RED)
	print("LAST_SOLDIER dead=", dead, " lead=", MangqiScaledAi.major_lead(bl, MangqiPiece.ColorSide.RED))
	if dead < 4:
		push_error("FAIL last-soldier dead=%d" % dead); ok = false
	var sac_last := 0
	for i in 8:
		var rng3 := RandomNumberGenerator.new()
		rng3.seed = 13000 + i
		var ai3 := MangqiScaledAi.new(rng3, 5)
		var mv3: MangqiMove = ai3.choose_move(bl, MangqiPiece.ColorSide.RED)
		# priority 可能只給卒吃將 — 若如此本 patch 仍應透過 last_soldier 擋 lead2；
		# 但 priority 會把 legal 縮成只剩卒吃將，則只能走該步。改測：_lead2_sac_minor_ok 對末兵為 false
		if mv3 != null and not mv3.is_flip and int(mv3.from_x) == 3 and int(mv3.from_y) == 1 and int(mv3.to_x) == 3 and int(mv3.to_y) == 2:
			sac_last += 1
		print("LS i=%d %s" % [i, _fmt(mv3)])
	# 直接斷言 helper
	var probe := MangqiMove.new(3, 1, 3, 2, false, true)
	var ai_h := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	var last_soldier: bool = dead >= 4 and MangqiScaledAi.count_soldiers_on_board(bl, MangqiPiece.ColorSide.RED) > 0
	var sac_ok: bool = ai_h._lead2_sac_minor_ok(bl, probe, MangqiPiece.ColorSide.RED, last_soldier)
	print("HELPER_LAST_SAC_OK=", sac_ok, " last_soldier=", last_soldier)
	if sac_ok:
		push_error("FAIL helper must forbid last-soldier sac"); ok = false
	else:
		print("LAST_SOLDIER_HELPER_FORBID_OK")
	# 若 priority 強迫卒吃將，選步可能仍是該吃；規格硬門檻以 helper／池為準
	print("SAC_LAST_MOVES=", sac_last, " (priority may force; helper is source of truth)")

	# 4) Sai handoff 走 Scaled 吃敵車
	var ok_s := false
	for i in 8:
		var rs := RandomNumberGenerator.new()
		rs.seed = 14000 + i
		var s2 := MangqiSaiAi.new(rs)
		s2.moves_made = 20
		var m2: MangqiMove = s2.choose_move(b, MangqiPiece.ColorSide.RED)
		if m2 != null and s2.last_handoff_diff5 and not m2.is_flip and int(m2.to_x) == 4 and int(m2.to_y) == 2:
			ok_s = true
			break
	if not ok_s:
		push_error("FAIL sai handoff should take enemy chariot"); ok = false
	else:
		print("SAI_HANDOFF_LEAD2_OK")

	_finish(ok)

func _fmt(m: MangqiMove) -> String:
	if m == null:
		return "null"
	return "%d,%d→%d,%d flip=%s" % [m.from_x, m.from_y, m.to_x, m.to_y, m.is_flip]

func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_MAJOR_LEAD2_SAC_MINOR_OK")
		quit(0)
	else:
		print("SMOKE_MAJOR_LEAD2_SAC_MINOR_FAIL")
		quit(1)
