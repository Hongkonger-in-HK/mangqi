## Smoke: 難度3 不委託 Mid／Grok，走 Scaled _choose_with_eff. SMOKE_DIFF3_SCALED_PATH_OK
## Docs/AI_PATCH_DIFF3_NO_MID_DELEGATE_20261101.md
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	# 0) 原始碼：無 Mid 委託／無 _mid
	var f := FileAccess.open("res://scripts/ai/scaled_ai.gd", FileAccess.READ)
	if f == null:
		push_error("FAIL open scaled_ai.gd"); ok = false
		_finish(ok)
		return
	var src: String = f.get_as_text()
	f.close()
	if "MangqiMidAi.new" in src or "var _mid" in src or "if aggression == 3:" in src:
		push_error("FAIL scaled_ai still delegates Mid"); ok = false
	else:
		print("SRC_NO_MID_DELEGATE_OK")

	# 1) aggression=3 可選步；moves_made 由 Scaled 自增（非 Mid）
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var s3 := MangqiScaledAi.new(rng, 3)
	if s3.aggression != 3:
		push_error("FAIL aggression != 3"); ok = false
	MangqiPiece.reset_id_counter()
	var b0 := MangqiBoard.new()
	b0.clear()
	b0.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	b0.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b0.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	var before_mm: int = s3.moves_made
	var m3: MangqiMove = s3.choose_move(b0, MangqiPiece.ColorSide.RED)
	if m3 == null:
		push_error("FAIL DIFF3 choose_move null"); ok = false
	elif s3.moves_made != before_mm + 1:
		push_error("FAIL DIFF3 moves_made not incremented by Scaled got %d" % s3.moves_made); ok = false
	else:
		print("DIFF3_CHOOSE_SCALED_OK")

	# 2) scaled_piece_value／major_lead／effective_aggression 對 DIFF3 生效
	#    base=3 + lead1 → eff=4；base=3 + lead2 → eff=5
	if MangqiScaledAi.effective_aggression(3, 0) != 3:
		push_error("FAIL eff base3+0"); ok = false
	if MangqiScaledAi.effective_aggression(3, 1) != 4:
		push_error("FAIL eff base3+1"); ok = false
	if MangqiScaledAi.effective_aggression(3, 2) != 5:
		push_error("FAIL eff base3+2"); ok = false
	else:
		print("DIFF3_EFF_BASE_OK")

	MangqiPiece.reset_id_counter()
	var bm := MangqiBoard.new()
	bm.clear()
	# Red 明將+明車；Black 明將 → lead=1 → eff=4 for DIFF3
	bm.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	bm.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	bm.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	bm.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	bm.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, true))
	# 紅馬可吃黑炮（3,1 空→改：馬在 2,0 吃不到炮；放馬在 6,2 鄰炮）
	bm.set_piece(2, 0, null)
	bm.set_piece(6, 2, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	var lead: int = MangqiScaledAi.major_lead(bm, MangqiPiece.ColorSide.RED)
	if lead != 1:
		push_error("FAIL major_lead want 1 got %d" % lead); ok = false
	else:
		print("DIFF3_MAJOR_LEAD_OK lead=", lead)
	var horse_v: int = MangqiScaledAi.scaled_piece_value(bm, MangqiPiece.ColorSide.RED, MangqiPiece.Type.HORSE)
	var cannon_v: int = MangqiScaledAi.scaled_piece_value(bm, MangqiPiece.ColorSide.BLACK, MangqiPiece.Type.CANNON)
	if horse_v != 2000 or cannon_v != 1800:
		push_error("FAIL scaled values horse=%d cannon=%d" % [horse_v, cannon_v]); ok = false
	else:
		print("DIFF3_SCALED_VALUES_OK")

	var s3b := MangqiScaledAi.new(RandomNumberGenerator.new(), 3)
	var mv: MangqiMove = s3b.choose_move(bm, MangqiPiece.ColorSide.RED)
	if mv == null:
		push_error("FAIL DIFF3 on lead board null"); ok = false
	else:
		print("DIFF3_LEAD_BOARD_CHOOSE_OK")

	# 3) 選單 Grok 仍＝Mid（獨立）；DIFF3 仍＝Scaled aggression 3
	var sess_g := MangqiMatchSession.new()
	sess_g.start_match(MangqiMatchSession.AiLevel.MID, MangqiMatchSession.Mode.PVAI)
	var ai_g = sess_g.get("_ai")
	if ai_g == null or not (ai_g is MangqiMidAi):
		push_error("FAIL Grok/MID not MidAi"); ok = false
	else:
		print("GROK_STILL_MID_OK")
	var sess3 := MangqiMatchSession.new()
	sess3.start_match(MangqiMatchSession.AiLevel.DIFF3, MangqiMatchSession.Mode.PVAI)
	var ai3 = sess3.get("_ai")
	if ai3 == null or not (ai3 is MangqiScaledAi) or int((ai3 as MangqiScaledAi).aggression) != 3:
		push_error("FAIL DIFF3 session not Scaled agr3"); ok = false
	else:
		print("DIFF3_SESSION_SCALED_OK")

	# 4) AiEval 共用表未動
	if MangqiAiEval.material_value(MangqiPiece.Type.CHARIOT) != 78:
		push_error("FAIL AiEval polluted"); ok = false
	else:
		print("AIEVAL_UNCHANGED_OK")

	_finish(ok)

func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DIFF3_SCALED_PATH_OK")
		quit(0)
	else:
		print("SMOKE_DIFF3_SCALED_PATH_FAIL")
		quit(1)
