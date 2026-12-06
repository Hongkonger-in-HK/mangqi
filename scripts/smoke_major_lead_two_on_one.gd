## Smoke: major_lead≥1 2打1＋同歸於盡換車／換將＋避長捉. SMOKE_MAJOR_LEAD_TWO_ON_ONE_OK
## Docs/AI_PATCH_MAJOR_LEAD_TWO_ON_ONE_20261101.md
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	var f := FileAccess.open("res://scripts/ai/scaled_ai.gd", FileAccess.READ)
	var src: String = f.get_as_text()
	f.close()
	if "mutual_trade_caps" not in src or "_has_two_on_one_pair" not in src or "chase_ref" not in src:
		push_error("FAIL scaled missing two-on-one / mutual / chase"); ok = false
	else:
		print("SRC_SCALED_TWO_ON_ONE_OK")

	var fs := FileAccess.open("res://scripts/ai/sai_ai.gd", FileAccess.READ)
	var src_sai: String = fs.get_as_text()
	fs.close()
	if "chase_pass" not in src_sai or "_scaled5.chase_ref" not in src_sai:
		push_error("FAIL sai handoff missing chase pass"); ok = false
	else:
		print("SRC_SAI_CHASE_PASS_OK")

	# ------------------------------------------------------------------
	# 1) 雙車 vs 一車：吃敵車被反吃、換後 lead≥1 → 選該吃
	# ------------------------------------------------------------------
	MangqiPiece.reset_id_counter()
	var b1 := MangqiBoard.new()
	b1.clear()
	# Red majors 3；Black majors 2 → lead=1
	b1.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b1.set_piece(3, 2, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))  # 反吃落點
	# 閑子
	b1.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))

	var lead1: int = MangqiScaledAi.major_lead(b1, MangqiPiece.ColorSide.RED)
	print("CH_TRADE lead=", lead1)
	if lead1 < 1:
		push_error("FAIL ch-trade setup lead=%d" % lead1); ok = false

	var probe_ch := MangqiMove.new(2, 1, 3, 1, false, true)
	var ai_h := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	if not ai_h._mutual_trade_keeps_lead(b1, probe_ch, MangqiPiece.ColorSide.RED):
		push_error("FAIL helper mutual chariot trade should keep lead"); ok = false
	else:
		print("HELPER_MUTUAL_CHARIOT_OK")

	var hit_ch := 0
	var idle_el := 0
	for i in 10:
		var rng := RandomNumberGenerator.new()
		rng.seed = 21000 + i * 7
		var ai := MangqiScaledAi.new(rng, 5)
		var mv: MangqiMove = ai.choose_move(b1, MangqiPiece.ColorSide.RED)
		if mv == null:
			push_error("FAIL ch-trade null i=%d" % i); ok = false
			continue
		if not mv.is_flip and int(mv.to_x) == 3 and int(mv.to_y) == 1:
			hit_ch += 1
		elif not mv.is_flip and int(mv.from_x) == 7 and int(mv.from_y) == 3:
			idle_el += 1
		print("CH i=%d %s" % [i, _fmt(mv)])
	print("HIT_CH_TRADE=", hit_ch, " IDLE_EL=", idle_el)
	if hit_ch < 8:
		push_error("FAIL must take mutual chariot hits=%d" % hit_ch); ok = false
	elif idle_el > 1:
		push_error("FAIL must not idle elephant idle=%d" % idle_el); ok = false
	else:
		print("MUTUAL_CHARIOT_TRADE_OK")

	# ------------------------------------------------------------------
	# 2a) 將＋卒 vs 敵將：卒吃將被反吃、換後 lead≥1 → 選該吃（換將逼兌）
	# ------------------------------------------------------------------
	MangqiPiece.reset_id_counter()
	var b2 := MangqiBoard.new()
	b2.clear()
	# Red: GEN+2 CHARIOT=3；Black: GEN only=1 → lead=2（換將後仍≥1）
	b2.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b2.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b2.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b2.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b2.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	# 反吃卒：黑士
	b2.set_piece(4, 2, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	# 多餘兵避免末兵
	b2.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b2.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b2.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b2.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))

	var lead2: int = MangqiScaledAi.major_lead(b2, MangqiPiece.ColorSide.RED)
	print("GEN_TRADE lead=", lead2)
	var probe_g := MangqiMove.new(3, 1, 4, 1, false, true)
	var ai_g := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	if not ai_g._mutual_trade_keeps_lead(b2, probe_g, MangqiPiece.ColorSide.RED):
		push_error("FAIL helper mutual gen trade (soldier) should keep lead"); ok = false
	else:
		print("HELPER_MUTUAL_GEN_OK")

	# 換後 lead（手算）：卒吃將後反吃卒 → 紅仍 3 majors，黑 0 → lead≥1
	var hit_gen := 0
	for i in 8:
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = 22000 + i
		var ai2 := MangqiScaledAi.new(rng2, 5)
		var mv2: MangqiMove = ai2.choose_move(b2, MangqiPiece.ColorSide.RED)
		if mv2 != null and not mv2.is_flip and int(mv2.to_x) == 4 and int(mv2.to_y) == 1:
			hit_gen += 1
		print("GEN i=%d %s" % [i, _fmt(mv2)])
	print("HIT_GEN_TRADE=", hit_gen)
	if hit_gen < 6:
		push_error("FAIL must take mutual gen (soldier) hits=%d" % hit_gen); ok = false
	else:
		print("MUTUAL_GEN_TRADE_OK")

	# ------------------------------------------------------------------
	# 2b) 將＋卒雙壓：無即吃時選卒逼／將封逃，非無關閑步
	# ------------------------------------------------------------------
	MangqiPiece.reset_id_counter()
	var b2b := MangqiBoard.new()
	b2b.clear()
	b2b.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b2b.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b2b.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b2b.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b2b.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	# 無關閑象
	b2b.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	# 黑暗車（不計 major）
	b2b.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, false))

	var lead2b: int = MangqiScaledAi.major_lead(b2b, MangqiPiece.ColorSide.RED)
	print("DUAL_PRESS lead=", lead2b, " has21=", MangqiScaledAi.new()._has_two_on_one_pair(b2b, MangqiPiece.ColorSide.RED))
	if lead2b < 1:
		push_error("FAIL dual-press lead"); ok = false

	var good_21 := 0
	var idle_el2 := 0
	for i in 12:
		var rng3 := RandomNumberGenerator.new()
		rng3.seed = 23000 + i * 5
		var ai3 := MangqiScaledAi.new(rng3, 5)
		var mv3: MangqiMove = ai3.choose_move(b2b, MangqiPiece.ColorSide.RED)
		if mv3 == null:
			push_error("FAIL dual null"); ok = false
			continue
		var from_gen := int(mv3.from_x) == 1 and int(mv3.from_y) == 1
		var from_sol := int(mv3.from_x) == 5 and int(mv3.from_y) == 1
		var advances := false
		if not mv3.is_flip and (from_gen or from_sol):
			advances = ai3._advances_two_on_one(b2b, mv3, MangqiPiece.ColorSide.RED)
		if advances:
			good_21 += 1
		elif not mv3.is_flip and int(mv3.from_x) == 7 and int(mv3.from_y) == 3:
			idle_el2 += 1
		print("DP i=%d %s adv=%s" % [i, _fmt(mv3), advances])
	print("GOOD_21=", good_21, " IDLE_EL2=", idle_el2)
	if good_21 < 8:
		push_error("FAIL dual-press must prefer gen/sol approach hits=%d" % good_21); ok = false
	elif idle_el2 > 2:
		push_error("FAIL dual-press idle elephant=%d" % idle_el2); ok = false
	else:
		print("TWO_ON_ONE_DUAL_PRESS_OK")

	# ------------------------------------------------------------------
	# 3) Sai handoff 長捉將滿警告：不選延長閑追
	# ------------------------------------------------------------------
	MangqiPiece.reset_id_counter()
	var b3 := MangqiBoard.new()
	b3.clear()
	var ch := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var tg := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true)
	# 車在 (2,0)，敵將 (2,2)；一步 (2,0)→(2,1) 落地貼將＝延長長捉；車不能吃將
	b3.set_piece(2, 0, ch)
	b3.set_piece(2, 2, tg)
	# 另有己暗可翻、以及遠方子
	b3.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	b3.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b3.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b3.set_piece(5, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	# 紅將遠方（majors）
	b3.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))

	var chase := MangqiChaseDelay.new()
	chase.warning_count = 2
	chase.current_pursuit_side = int(MangqiPiece.ColorSide.RED)
	chase.current_pursuit_chaser_id = ch.id
	chase.current_pursuit_target_id = tg.id
	chase.pursuit_streak = 4  # 再延 → streak5 → 第三警 → 判負

	# 單元：逼近著應 ban
	var stick := MangqiMove.new(2, 0, 2, 1, false, false)  # 落地貼 (2,2)
	var ai_c := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai_c.chase_ref = chase
	if not MangqiBoard.are_adjacent(2, 1, 2, 2):
		push_error("FAIL chase setup adj"); ok = false
	elif not ai_c._chase_ban_quiet(b3, stick, MangqiPiece.ColorSide.RED):
		push_error("FAIL chase ban should trigger on extend"); ok = false
	else:
		print("CHASE_BAN_UNIT_OK")
	# 預覽確認 would_lose
	var prev: Dictionary = chase.preview_observe(b3, stick, int(MangqiPiece.ColorSide.RED))
	print("CHASE_PREVIEW warn=", prev.get("warned"), " lose=", prev.get("would_lose"), " streak=", prev.get("pursuit_streak"))

	var extend_hits := 0
	var any_ok := 0
	for i in 10:
		var rng4 := RandomNumberGenerator.new()
		rng4.seed = 24000 + i
		var sai := MangqiSaiAi.new(rng4)
		sai.moves_made = 20
		sai.chase_ref = chase
		var mv4: MangqiMove = sai.choose_move(b3, MangqiPiece.ColorSide.RED, chase)
		if mv4 == null or not sai.last_handoff_diff5:
			push_error("FAIL chase handoff null/handoff i=%d" % i); ok = false
			continue
		any_ok += 1
		# 延長：同追車安靜落到貼目標
		if (
			not mv4.is_flip
			and not mv4.is_capture
			and int(mv4.from_x) == 2
			and int(mv4.from_y) == 0
			and MangqiBoard.are_adjacent(mv4.to_x, mv4.to_y, 2, 2)
		):
			extend_hits += 1
		print("CHASE i=%d %s handoff=%s" % [i, _fmt(mv4), sai.last_handoff_diff5])
	print("EXTEND_HITS=", extend_hits, " ANY=", any_ok)
	if extend_hits > 0:
		push_error("FAIL handoff must not extend quiet chase hits=%d" % extend_hits); ok = false
	elif any_ok < 8:
		push_error("FAIL chase choose too few"); ok = false
	else:
		print("SAI_HANDOFF_CHASE_AVOID_OK")

	_finish(ok)

func _fmt(m: MangqiMove) -> String:
	if m == null:
		return "null"
	return "%d,%d→%d,%d flip=%s cap=%s" % [m.from_x, m.from_y, m.to_x, m.to_y, m.is_flip, m.is_capture]

func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_MAJOR_LEAD_TWO_ON_ONE_OK")
		quit(0)
	else:
		print("SMOKE_MAJOR_LEAD_TWO_ON_ONE_FAIL")
		quit(1)
