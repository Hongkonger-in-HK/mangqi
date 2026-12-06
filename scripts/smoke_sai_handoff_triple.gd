## Smoke: Sai handoff_target 可切 DIFF5／Mid／GPT；預設仍 DIFF5。SMOKE_SAI_HANDOFF_TRIPLE_OK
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

	# 0) 預設 handoff_target=diff5
	var sai0 := MangqiSaiAi.new(RandomNumberGenerator.new())
	if sai0.handoff_target != "diff5":
		push_error("FAIL default handoff_target want diff5 got %s" % sai0.handoff_target); ok = false
	else:
		print("DEFAULT_HANDOFF_DIFF5_OK")

	# 1) mm=19 不論 target 仍 Sai
	var sai9 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai9.handoff_enabled = true
	sai9.handoff_target = "gpt"
	sai9.moves_made = 19
	var m9: MangqiMove = sai9.choose_move(shb, MangqiPiece.ColorSide.RED)
	if m9 == null or sai9.last_handoff_gpt or sai9.last_handoff_diff5 or sai9.last_handoff_grok:
		push_error("FAIL mm=19 must stay Sai"); ok = false
	elif sai9._easy != null or sai9._mid != null or sai9._scaled5 != null:
		push_error("FAIL mm=19 must not build handoff brain"); ok = false
	else:
		print("STAY_SAI_AT_9_OK")

	# 2) mm=20 default → DIFF5
	var sai_d := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai_d.handoff_enabled = true
	sai_d.moves_made = 20
	var md: MangqiMove = sai_d.choose_move(shb, MangqiPiece.ColorSide.RED)
	if md == null or not sai_d.last_handoff_diff5 or sai_d.last_handoff_grok or sai_d.last_handoff_gpt:
		push_error("FAIL enabled=true@20 want DIFF5 flags"); ok = false
	elif sai_d._scaled5 == null or int(sai_d._scaled5.aggression) != 5:
		push_error("FAIL default@10 Scaled agr5"); ok = false
	elif not sai_d._scaled5.omniscient or not sai_d._scaled5.prefer_own_flip or not sai_d._scaled5.sai_v8_legacy:
		push_error("FAIL default@10 missing omni/prefer/v8 flags"); ok = false
	else:
		print("HANDOFF_DIFF5_OK")

	# 3) mm=20 target=mid → Grok
	var sai_m := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai_m.handoff_enabled = true
	sai_m.handoff_target = "mid"
	sai_m.moves_made = 20
	var mm: MangqiMove = sai_m.choose_move(shb, MangqiPiece.ColorSide.RED)
	if mm == null or not sai_m.last_handoff_grok or sai_m.last_handoff_diff5 or sai_m.last_handoff_gpt:
		push_error("FAIL mid@10 want GROK flags"); ok = false
	elif sai_m._mid == null or not (sai_m._mid is MangqiMidAi):
		push_error("FAIL mid@10 must hold MidAi"); ok = false
	elif sai_m._scaled5 != null or sai_m._easy != null:
		push_error("FAIL mid@10 must not build Scaled/Easy"); ok = false
	else:
		print("HANDOFF_GROK_OK")

	# 4) mm=20 target=gpt → Easy
	var sai_g := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai_g.handoff_enabled = true
	sai_g.handoff_target = "gpt"
	sai_g.moves_made = 20
	var mg: MangqiMove = sai_g.choose_move(shb, MangqiPiece.ColorSide.RED)
	if mg == null or not sai_g.last_handoff_gpt or sai_g.last_handoff_diff5 or sai_g.last_handoff_grok:
		push_error("FAIL gpt@10 want GPT flags"); ok = false
	elif sai_g._easy == null or not (sai_g._easy is MangqiEasyAi):
		push_error("FAIL gpt@10 must hold EasyAi"); ok = false
	elif sai_g._scaled5 != null or sai_g._mid != null:
		push_error("FAIL gpt@10 must not build Scaled/Mid"); ok = false
	else:
		print("HANDOFF_GPT_OK")

	# 5) 選單 Sai 仍預設；選單 Grok／DIFF5 未污染
	var sess_s := MangqiMatchSession.new()
	sess_s.start_match(MangqiMatchSession.AiLevel.SAI, MangqiMatchSession.Mode.PVAI)
	var ai_s = sess_s.get("_ai")
	if ai_s == null or not (ai_s is MangqiSaiAi):
		push_error("FAIL Sai session not SaiAi"); ok = false
	elif (ai_s as MangqiSaiAi).handoff_target != "diff5":
		push_error("FAIL menu Sai handoff_target polluted"); ok = false
	else:
		print("MENU_SAI_DEFAULT_OK")
	var sess_g := MangqiMatchSession.new()
	sess_g.start_match(MangqiMatchSession.AiLevel.MID, MangqiMatchSession.Mode.PVAI)
	if sess_g.get("_ai") == null or not (sess_g.get("_ai") is MangqiMidAi):
		push_error("FAIL menu Grok not Mid"); ok = false
	else:
		print("MENU_GROK_OK")
	var sess5 := MangqiMatchSession.new()
	sess5.start_match(MangqiMatchSession.AiLevel.DIFF5, MangqiMatchSession.Mode.PVAI)
	var a5 = sess5.get("_ai")
	if a5 == null or not (a5 is MangqiScaledAi) or int((a5 as MangqiScaledAi).aggression) != 5:
		push_error("FAIL menu DIFF5"); ok = false
	else:
		print("MENU_DIFF5_OK")

	if ok:
		print("SMOKE_SAI_HANDOFF_TRIPLE_OK")
		quit(0)
	else:
		print("SMOKE_SAI_HANDOFF_TRIPLE_FAIL")
		quit(1)
