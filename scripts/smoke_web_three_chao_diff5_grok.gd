## Smoke: classic menu only 超 Sai／難5／Grok. SMOKE_WEB_THREE_CHAO_DIFF5_GROK_OK
## Docs/AI_PATCH_WEB_THREE_CHAO_DIFF5_GROK_20261104.md
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true
	var h: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = h.new()
	get_root().add_child(home)
	await process_frame
	await process_frame
	home.accounts.current_player = {"username": "T", "rating": 1200}
	home._refresh_setup_diff_options()
	var want := ["超 Sai", "難5", "Grok"]
	var classic: Array = []
	for i in home._setup_diff.item_count:
		classic.append(home._setup_diff.get_item_text(i))
	if classic != want:
		push_error("FAIL classic menu %s want %s" % [str(classic), str(want)])
		ok = false
	# ids: CHAO_SAI=12, DIFF5=11, MID=1
	var ids: Array = []
	for i in home._setup_diff.item_count:
		ids.append(home._setup_diff.get_item_id(i))
	var want_ids := [
		int(MangqiMatchSession.AiLevel.CHAO_SAI),
		int(MangqiMatchSession.AiLevel.DIFF5),
		int(MangqiMatchSession.AiLevel.MID),
	]
	if ids != want_ids:
		push_error("FAIL classic ids %s want %s" % [str(ids), str(want_ids)])
		ok = false
	if home._setup_diff.get_selected_id() != int(MangqiMatchSession.AiLevel.CHAO_SAI):
		push_error("FAIL classic default not 超 Sai")
		ok = false
	# labels
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.CHAO_SAI) != "超 Sai":
		push_error("FAIL CHAO_SAI label")
		ok = false
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.DIFF5) != "難5":
		push_error("FAIL DIFF5 label want 難5")
		ok = false
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.MID) != "Grok":
		push_error("FAIL MID label")
		ok = false
	# engines
	var s_chao := MangqiMatchSession.new()
	s_chao.start_match(MangqiMatchSession.AiLevel.CHAO_SAI, MangqiMatchSession.Mode.PVAI)
	var ai_chao = s_chao.get("_ai")
	if not (ai_chao is MangqiSaiAi):
		push_error("FAIL CHAO_SAI must be MangqiSaiAi")
		ok = false
	elif not bool(ai_chao.handoff_enabled):
		push_error("FAIL CHAO_SAI handoff_enabled want true")
		ok = false
	elif str(ai_chao.handoff_target).to_lower() != "diff5":
		push_error("FAIL CHAO_SAI handoff_target want diff5")
		ok = false
	else:
		print("ENGINE_CHAO_SAI_OK handoff=true target=diff5")
	# pure Sai (HARD) still no handoff by default
	var s_hard := MangqiMatchSession.new()
	s_hard.start_match(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVAI)
	var ai_hard = s_hard.get("_ai")
	if not (ai_hard is MangqiSaiAi) or bool(ai_hard.handoff_enabled):
		push_error("FAIL HARD/pure Sai must handoff_enabled=false")
		ok = false
	else:
		print("ENGINE_PURE_SAI_HANDOFF_OFF_OK")
	var s5 := MangqiMatchSession.new()
	s5.start_match(MangqiMatchSession.AiLevel.DIFF5, MangqiMatchSession.Mode.PVAI)
	var ai5 = s5.get("_ai")
	if not (ai5 is MangqiScaledAi) or int(ai5.aggression) != 5:
		push_error("FAIL DIFF5 not Scaled agr5")
		ok = false
	else:
		print("ENGINE_DIFF5_OK")
	var sg := MangqiMatchSession.new()
	sg.start_match(MangqiMatchSession.AiLevel.MID, MangqiMatchSession.Mode.PVAI)
	if not (sg.get("_ai") is MangqiMidAi):
		push_error("FAIL Grok/MID not MidAi")
		ok = false
	else:
		print("ENGINE_GROK_OK")
	# Elo align three（不改算法；CHAO=DIFF5=1550；MID=1600）
	var r_chao := MangqiEloCalculator.get_ai_virtual_rating(MangqiMatchSession.AiLevel.CHAO_SAI)
	var r5 := MangqiEloCalculator.get_ai_virtual_rating(MangqiMatchSession.AiLevel.DIFF5)
	var rg := MangqiEloCalculator.get_ai_virtual_rating(MangqiMatchSession.AiLevel.MID)
	if r_chao != 1550 or r5 != 1550 or rg != 1600:
		push_error("FAIL elo chao=%d diff5=%d grok=%d" % [r_chao, r5, rg])
		ok = false
	else:
		print("ELO_THREE_OK chao=1550 diff5=1550 grok=1600")
	# runtime：選單 CHAO_SAI 實例 @20 → DIFF5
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
	var sai: MangqiSaiAi = ai_chao
	sai.moves_made = 20
	var mv: MangqiMove = sai.choose_move(shb, MangqiPiece.ColorSide.RED)
	if mv == null or not sai.last_handoff_diff5:
		push_error("FAIL CHAO_SAI@20 must handoff DIFF5")
		ok = false
	else:
		print("CHAO_SAI_HANDOFF20_OK")
	if ok:
		print("SMOKE_WEB_THREE_CHAO_DIFF5_GROK_OK classic=", classic, " ids=", ids)
		quit(0)
	else:
		print("SMOKE_WEB_THREE_CHAO_DIFF5_GROK_FAIL")
		quit(1)
