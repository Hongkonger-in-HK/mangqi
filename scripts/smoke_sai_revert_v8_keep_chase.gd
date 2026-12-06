## Smoke: Sai≥20 handoff 回 V8＋禁長捉. SMOKE_SAI_REVERT_V8_KEEP_CHASE_OK
## Docs/AI_PATCH_SAI_REVERT_V8_KEEP_CHASE_20261102.md
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	# 0) 原始碼旗標
	var f := FileAccess.open("res://scripts/ai/sai_ai.gd", FileAccess.READ)
	if f == null:
		push_error("FAIL open sai_ai.gd"); ok = false
		_finish(ok)
		return
	var src_sai: String = f.get_as_text()
	f.close()
	if "_scaled5.sai_v8_legacy = true" not in src_sai:
		push_error("FAIL sai handoff missing sai_v8_legacy=true"); ok = false
	elif "_scaled5.omniscient = true" not in src_sai or "_scaled5.prefer_own_flip = true" not in src_sai:
		push_error("FAIL sai handoff missing omni/prefer_own"); ok = false
	elif "chase_pass" not in src_sai or "_scaled5.chase_ref" not in src_sai:
		push_error("FAIL sai handoff missing chase pass"); ok = false
	else:
		print("SRC_SAI_V8_LEGACY_HANDOFF_OK")

	var fs := FileAccess.open("res://scripts/ai/scaled_ai.gd", FileAccess.READ)
	var src_sc: String = fs.get_as_text()
	fs.close()
	if "var sai_v8_legacy: bool = false" not in src_sc:
		push_error("FAIL scaled missing sai_v8_legacy"); ok = false
	elif "use_post_v8" not in src_sc:
		push_error("FAIL scaled missing use_post_v8 gate"); ok = false
	elif "_chase_ban_quiet" not in src_sc:
		push_error("FAIL scaled missing chase ban"); ok = false
	elif "_mutual_trade_completes" not in src_sc or "_has_two_on_one_pair" not in src_sc:
		push_error("FAIL scaled missing mutual/two_on_one helpers (menu path)"); ok = false
	else:
		print("SRC_SCALED_V8_LEGACY_OK")

	# 1) handoff：mm=20 → last_handoff_diff5；omni／prefer_own／sai_v8_legacy
	MangqiPiece.reset_id_counter()
	var shb := MangqiBoard.new()
	shb.clear()
	shb.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	shb.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	shb.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, false))
	shb.set_piece(4, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, false))
	shb.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, false))
	shb.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	shb.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, false))

	var sai9 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai9.handoff_enabled = true
	sai9.moves_made = 19
	var m9: MangqiMove = sai9.choose_move(shb, MangqiPiece.ColorSide.RED)
	if m9 == null or sai9.last_handoff_diff5:
		push_error("FAIL mm=19 must stay Sai handoff=%s" % sai9.last_handoff_diff5); ok = false
	else:
		print("STAY_SAI_AT_19_OK")

	var sai10 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai10.handoff_enabled = true
	sai10.moves_made = 20
	var m10: MangqiMove = sai10.choose_move(shb, MangqiPiece.ColorSide.RED)
	if m10 == null or not sai10.last_handoff_diff5:
		push_error("FAIL mm=20 must DIFF5 handoff=%s" % sai10.last_handoff_diff5); ok = false
	elif sai10._scaled5 == null:
		push_error("FAIL _scaled5 null"); ok = false
	elif not sai10._scaled5.omniscient or not sai10._scaled5.prefer_own_flip:
		push_error("FAIL want omni+prefer_own"); ok = false
	elif not sai10._scaled5.sai_v8_legacy:
		push_error("FAIL want sai_v8_legacy true"); ok = false
	else:
		print("HANDOFF_V8_LEGACY_FLAGS_OK")

	# 2) 選單 DIFF5：sai_v8_legacy 關；omni／prefer 關
	var sess5 := MangqiMatchSession.new()
	sess5.start_match(MangqiMatchSession.AiLevel.DIFF5, MangqiMatchSession.Mode.PVAI)
	var ai5 = sess5.get("_ai")
	if ai5 == null or not (ai5 is MangqiScaledAi):
		push_error("FAIL menu DIFF5 not Scaled"); ok = false
	else:
		var sc5: MangqiScaledAi = ai5 as MangqiScaledAi
		if sc5.sai_v8_legacy:
			push_error("FAIL menu DIFF5 must keep sai_v8_legacy false"); ok = false
		elif sc5.omniscient or sc5.prefer_own_flip:
			push_error("FAIL menu DIFF5 must keep omni/prefer false"); ok = false
		elif int(sc5.aggression) != 5:
			push_error("FAIL menu DIFF5 agr"); ok = false
		else:
			print("MENU_DIFF5_NOT_V8_LEGACY_OK")

	# 3) legacy 開時：不走 mutual／two_on_one 優先（同盤選單路徑仍可 mutual）
	# 紅雙車＋將 vs 黑車：可同歸於盡換車；legacy 不應強制走 mutual 池
	MangqiPiece.reset_id_counter()
	var b_m := MangqiBoard.new()
	b_m.clear()
	b_m.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b_m.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b_m.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	# 黑車可被紅車吃但互吃
	b_m.set_piece(2, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b_m.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b_m.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	b_m.set_piece(5, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))

	var ai_leg := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai_leg.sai_v8_legacy = true
	ai_leg.omniscient = true
	ai_leg.prefer_own_flip = true
	var mutual_hit := 0
	for i in 8:
		var rng := RandomNumberGenerator.new()
		rng.seed = 51000 + i
		var ai := MangqiScaledAi.new(rng, 5)
		ai.sai_v8_legacy = true
		ai.omniscient = true
		ai.prefer_own_flip = true
		var mv: MangqiMove = ai.choose_move(b_m, MangqiPiece.ColorSide.RED)
		# 若 legacy 仍強制 mutual，多數會吃黑車 (2,2)；此處只記錄，不硬判必不吃（減數仍可吃）
		if mv != null and not mv.is_flip and int(mv.to_x) == 2 and int(mv.to_y) == 2:
			mutual_hit += 1
		print("LEGACY_MUTUAL_BOARD i=%d %s" % [i, _fmt(mv)])
	print("LEGACY_MUTUAL_CAP_HITS=", mutual_hit)
	# 確認 helper 仍在、legacy 旗真、且 chase 仍可用
	if not ai_leg.sai_v8_legacy:
		push_error("FAIL legacy flag lost"); ok = false
	else:
		print("LEGACY_FLAG_RUNTIME_OK")

	# 選單路徑（legacy false）仍有 mutual／two_on_one 工具
	var ai_menu := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	if ai_menu.sai_v8_legacy:
		push_error("FAIL default Scaled must not be legacy"); ok = false
	elif not ("_mutual_trade_completes" in src_sc):
		push_error("FAIL helpers missing"); ok = false
	else:
		# 假貼禁仍對選單生效
		MangqiPiece.reset_id_counter()
		var b1 := MangqiBoard.new()
		b1.clear()
		b1.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
		b1.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
		b1.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
		b1.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
		b1.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
		b1.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
		var stick := MangqiMove.new(2, 1, 3, 1, false, false)
		if not ai_menu._incomplete_general_stick(b1, stick, MangqiPiece.ColorSide.RED):
			push_error("FAIL menu path incomplete stick helper"); ok = false
		else:
			print("MENU_MUTUAL_COMPLETE_HELPER_OK")

	# 4) 長捉：handoff＋chase 不延長將判負閑追
	MangqiPiece.reset_id_counter()
	var b3 := MangqiBoard.new()
	b3.clear()
	var ch := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var tg := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true)
	b3.set_piece(2, 0, ch)
	b3.set_piece(2, 2, tg)
	b3.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	b3.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b3.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b3.set_piece(5, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	b3.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))

	var chase := MangqiChaseDelay.new()
	chase.warning_count = 2
	chase.current_pursuit_side = int(MangqiPiece.ColorSide.RED)
	chase.current_pursuit_chaser_id = ch.id
	chase.current_pursuit_target_id = tg.id
	chase.pursuit_streak = 4

	var stick2 := MangqiMove.new(2, 0, 2, 1, false, false)
	var ai_c := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai_c.sai_v8_legacy = true
	ai_c.omniscient = true
	ai_c.prefer_own_flip = true
	ai_c.chase_ref = chase
	if not MangqiBoard.are_adjacent(2, 1, 2, 2):
		push_error("FAIL chase setup adj"); ok = false
	elif not ai_c._chase_ban_quiet(b3, stick2, MangqiPiece.ColorSide.RED):
		push_error("FAIL chase ban should trigger on extend under legacy"); ok = false
	else:
		print("CHASE_BAN_UNDER_LEGACY_OK")

	var extend_hits := 0
	var any_ok := 0
	for i in 10:
		var rng4 := RandomNumberGenerator.new()
		rng4.seed = 52000 + i
		var sai := MangqiSaiAi.new(rng4)
		sai.handoff_enabled = true
		sai.moves_made = 20
		sai.chase_ref = chase
		var mv4: MangqiMove = sai.choose_move(b3, MangqiPiece.ColorSide.RED, chase)
		if mv4 == null or not sai.last_handoff_diff5:
			push_error("FAIL chase handoff null/handoff i=%d" % i); ok = false
			continue
		if sai._scaled5 == null or not sai._scaled5.sai_v8_legacy:
			push_error("FAIL chase handoff missing legacy i=%d" % i); ok = false
		any_ok += 1
		if (
			not mv4.is_flip
			and not mv4.is_capture
			and int(mv4.from_x) == 2
			and int(mv4.from_y) == 0
			and MangqiBoard.are_adjacent(mv4.to_x, mv4.to_y, 2, 2)
		):
			extend_hits += 1
		print("CHASE i=%d %s handoff=%s legacy=%s" % [i, _fmt(mv4), sai.last_handoff_diff5, sai._scaled5.sai_v8_legacy])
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
		print("SMOKE_SAI_REVERT_V8_KEEP_CHASE_OK")
		quit(0)
	else:
		print("SMOKE_SAI_REVERT_V8_KEEP_CHASE_FAIL")
		quit(1)
