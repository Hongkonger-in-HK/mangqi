## Smoke: handoff_enabled=false／target=none|self → 純 Sai 不委託。
## SAI_REWRITE_V1：選單／預設 handoff_enabled=false；chao_sai 須顯式 true。
## SMOKE_SAI_HANDOFF_OFF_OK
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _board() -> MangqiBoard:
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
	return shb

func _run() -> void:
	var ok := true
	var shb := _board()

	# 0) REWRITE_V1 預設：handoff_enabled=false、target 仍 diff5（chao_sai 開時用）
	var sai0 := MangqiSaiAi.new(RandomNumberGenerator.new())
	if sai0.handoff_enabled:
		push_error("FAIL default handoff_enabled want false (REWRITE_V1)"); ok = false
	elif sai0.handoff_target != "diff5":
		push_error("FAIL default handoff_target want diff5"); ok = false
	else:
		print("DEFAULT_HANDOFF_FALSE_OK")

	# 1) mm=20 default（enabled=false）→ 純 Sai，不委託
	var sai_d := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai_d.moves_made = 20
	var md: MangqiMove = sai_d.choose_move(shb, MangqiPiece.ColorSide.RED)
	if md == null or sai_d.last_handoff_diff5 or sai_d._scaled5 != null:
		push_error("FAIL default@20 must stay Sai (handoff off)"); ok = false
	else:
		print("DEFAULT_AT_20_PURE_SAI_OK")

	# 1b) 顯式 chao_sai：enabled=true @20 → DIFF5
	var sai_chao := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai_chao.handoff_enabled = true
	sai_chao.handoff_target = "diff5"
	sai_chao.moves_made = 20
	var mc: MangqiMove = sai_chao.choose_move(shb, MangqiPiece.ColorSide.RED)
	if mc == null or not sai_chao.last_handoff_diff5 or sai_chao._scaled5 == null:
		push_error("FAIL chao_sai@20 want DIFF5"); ok = false
	else:
		print("CHAO_SAI_EXPLICIT_DIFF5_OK")

	# 2) handoff_enabled=false @20 → 純 Sai，不建 Scaled／Mid／Easy
	var sai_off := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai_off.handoff_enabled = false
	sai_off.moves_made = 20
	var m_off: MangqiMove = sai_off.choose_move(shb, MangqiPiece.ColorSide.RED)
	if m_off == null:
		push_error("FAIL enabled=false@10 null move"); ok = false
	elif sai_off.last_handoff_diff5 or sai_off.last_handoff_grok or sai_off.last_handoff_gpt:
		push_error("FAIL enabled=false must not handoff flags"); ok = false
	elif sai_off._scaled5 != null or sai_off._mid != null or sai_off._easy != null:
		push_error("FAIL enabled=false must not build handoff brain"); ok = false
	else:
		print("HANDOFF_ENABLED_FALSE_OK")

	# 3) target=none @10 → 純 Sai
	var sai_n := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai_n.handoff_target = "none"
	sai_n.moves_made = 20
	var m_n: MangqiMove = sai_n.choose_move(shb, MangqiPiece.ColorSide.RED)
	if m_n == null or sai_n.last_handoff_diff5 or sai_n._scaled5 != null:
		push_error("FAIL target=none must stay Sai"); ok = false
	else:
		print("HANDOFF_TARGET_NONE_OK")

	# 4) target=self @10 → 純 Sai
	var sai_s := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai_s.handoff_target = "self"
	sai_s.moves_made = 20
	var m_s: MangqiMove = sai_s.choose_move(shb, MangqiPiece.ColorSide.RED)
	if m_s == null or sai_s.last_handoff_diff5 or sai_s._scaled5 != null:
		push_error("FAIL target=self must stay Sai"); ok = false
	else:
		print("HANDOFF_TARGET_SELF_OK")

	if ok:
		print("SMOKE_SAI_HANDOFF_OFF_OK")
		quit(0)
	else:
		print("SMOKE_SAI_HANDOFF_OFF_FAIL")
		quit(1)
