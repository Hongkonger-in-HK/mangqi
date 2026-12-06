## Smoke: Sai≥20→DIFF5 仍全知＋提高翻（尤己方）. SMOKE_SAI_DIFF5_OMNI_FLIP_OK
## Docs/AI_PATCH_SAI_DIFF5_OMNI_FLIP_20261101.md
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
	if "_scaled5.omniscient = true" not in src_sai or "_scaled5.prefer_own_flip = true" not in src_sai:
		push_error("FAIL sai handoff missing omniscient/prefer_own_flip"); ok = false
	else:
		print("SRC_SAI_HANDOFF_FLAGS_OK")

	var fs := FileAccess.open("res://scripts/ai/scaled_ai.gd", FileAccess.READ)
	var src_sc: String = fs.get_as_text()
	fs.close()
	if "var omniscient: bool = false" not in src_sc or "var prefer_own_flip: bool = false" not in src_sc:
		push_error("FAIL scaled missing flags"); ok = false
	else:
		print("SRC_SCALED_FLAGS_OK")

	# 1) mm=19 不進；mm=20 handoff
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
		print("OMNI_STAY_SAI_AT_19_OK")

	var sai10 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai10.handoff_enabled = true
	sai10.moves_made = 20
	var m10: MangqiMove = sai10.choose_move(shb, MangqiPiece.ColorSide.RED)
	if m10 == null or not sai10.last_handoff_diff5:
		push_error("FAIL mm=20 must DIFF5 handoff=%s" % sai10.last_handoff_diff5); ok = false
	elif sai10._scaled5 == null or not sai10._scaled5.omniscient or not sai10._scaled5.prefer_own_flip:
		push_error("FAIL _scaled5 flags want omni+prefer_own"); ok = false
	else:
		print("OMNI_HANDOFF_DIFF5_AT_20_OK")

	# 2) 無合格吃：多數選己暗翻（將／車暗）
	MangqiPiece.reset_id_counter()
	var bf := MangqiBoard.new()
	bf.clear()
	# 己暗將／車 + 對方暗 + 若干明子（無鄰接可吃）
	bf.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	bf.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, false))
	bf.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, false))
	bf.set_piece(0, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	bf.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, false))
	bf.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	bf.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	bf.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	bf.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	bf.set_piece(6, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	# 對方暗（多顆）＋遠方明將
	bf.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	bf.set_piece(5, 3, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, false))
	bf.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, false))
	bf.set_piece(4, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, false))
	bf.set_piece(3, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, false))
	bf.set_piece(2, 3, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, false))
	bf.set_piece(1, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false))
	bf.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false))
	# 再填暗子抬 dark 數（己暗炮馬等）
	bf.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, false))
	bf.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	bf.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, false))
	bf.set_piece(4, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false))
	bf.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false))
	bf.set_piece(7, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false))
	bf.set_piece(7, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, false))
	bf.set_piece(0, 2, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, false))
	bf.set_piece(1, 2, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, false))

	var dark_n: int = MangqiAiEval.count_dark(bf)
	print("FLIP_BOARD_DARK=", dark_n)
	var own_flip_n := 0
	var flip_n := 0
	var trials := 12
	for i in trials:
		var rng := RandomNumberGenerator.new()
		rng.seed = 8800 + i * 17
		var sai := MangqiSaiAi.new(rng)
		sai.handoff_enabled = true
		sai.moves_made = 20
		var mv: MangqiMove = sai.choose_move(bf, MangqiPiece.ColorSide.RED)
		if mv == null or not sai.last_handoff_diff5:
			push_error("FAIL flip-trial handoff i=%d" % i); ok = false
			continue
		if mv.is_flip:
			flip_n += 1
			var p: MangqiPiece = bf.get_piece(mv.from_x, mv.from_y)
			if p != null and p.color == MangqiPiece.ColorSide.RED:
				own_flip_n += 1
				print("OWN_FLIP_HIT seed=%d at %d,%d type=%s" % [8800 + i * 17, mv.from_x, mv.from_y, p.type])
			else:
				print("OPP_FLIP_HIT seed=%d at %d,%d" % [8800 + i * 17, mv.from_x, mv.from_y])
		else:
			print("NON_FLIP i=%d from=%d,%d to=%d,%d cap=%s" % [i, mv.from_x, mv.from_y, mv.to_x, mv.to_y, mv.is_capture])
	print("FLIP_OWN=%d FLIP_TOTAL=%d / %d" % [own_flip_n, flip_n, trials])
	# 多數為己翻（≥半且至少 1 次 flip）
	if flip_n < 1 or own_flip_n * 2 < flip_n or own_flip_n < trials / 3:
		push_error("FAIL expect majority own-dark flips got own=%d flip=%d trials=%d" % [own_flip_n, flip_n, trials]); ok = false
	else:
		print("OMNI_OWN_FLIP_MAJORITY_OK")

	# 對照：同盤無旗標 Scaled5 較常閑步／盲翻（印一例）
	var rng_c := RandomNumberGenerator.new()
	rng_c.seed = 8800
	var plain := MangqiScaledAi.new(rng_c, 5)
	var mv_plain: MangqiMove = plain.choose_move(bf, MangqiPiece.ColorSide.RED)
	var rng_s := RandomNumberGenerator.new()
	rng_s.seed = 8800
	var sai_c := MangqiSaiAi.new(rng_s)
	sai_c.handoff_enabled = true
	sai_c.moves_made = 20
	var mv_sai: MangqiMove = sai_c.choose_move(bf, MangqiPiece.ColorSide.RED)
	print(
		"COMPARE_PLAIN5 is_flip=%s vs SAI_HANDOFF is_flip=%s own=%s" % [
			mv_plain != null and mv_plain.is_flip,
			mv_sai != null and mv_sai.is_flip,
			mv_sai != null and mv_sai.is_flip and bf.get_piece(mv_sai.from_x, mv_sai.from_y) != null
				and bf.get_piece(mv_sai.from_x, mv_sai.from_y).color == MangqiPiece.ColorSide.RED
		]
	)

	# 3) 有白吃對方明子 → 仍吃不改翻
	MangqiPiece.reset_id_counter()
	var bc := MangqiBoard.new()
	bc.clear()
	bc.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	bc.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	bc.set_piece(0, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))  # 車可吃士
	bc.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	bc.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, false))
	bc.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	bc.set_piece(4, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false))
	bc.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false))
	bc.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, false))
	bc.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, false))
	bc.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	bc.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	bc.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	bc.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	bc.set_piece(6, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	var cap_ok_n := 0
	for i in 8:
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = 9100 + i
		var sai2 := MangqiSaiAi.new(rng2)
		sai2.moves_made = 12
		var mv2: MangqiMove = sai2.choose_move(bc, MangqiPiece.ColorSide.RED)
		if mv2 != null and not mv2.is_flip and int(mv2.to_x) == 0 and int(mv2.to_y) == 1:
			cap_ok_n += 1
	print("FREE_CAP_HITS=", cap_ok_n)
	if cap_ok_n < 6:
		push_error("FAIL free capture should beat flip hits=%d" % cap_ok_n); ok = false
	else:
		print("OMNI_FREE_CAP_OVER_FLIP_OK")

	# 4) 選單 DIFF5：旗標關、非全知
	var sess5 := MangqiMatchSession.new()
	sess5.start_match(MangqiMatchSession.AiLevel.DIFF5, MangqiMatchSession.Mode.PVAI)
	var ai5 = sess5.get("_ai")
	if ai5 == null or not (ai5 is MangqiScaledAi):
		push_error("FAIL menu DIFF5 not Scaled"); ok = false
	else:
		var sc5: MangqiScaledAi = ai5 as MangqiScaledAi
		if sc5.omniscient or sc5.prefer_own_flip:
			push_error("FAIL menu DIFF5 must keep flags false"); ok = false
		elif int(sc5.aggression) != 5:
			push_error("FAIL menu DIFF5 agr"); ok = false
		else:
			print("MENU_DIFF5_NOT_OMNI_OK")

	_finish(ok)

func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_SAI_DIFF5_OMNI_FLIP_OK")
		quit(0)
	else:
		print("SMOKE_SAI_DIFF5_OMNI_FLIP_FAIL")
		quit(1)
