## Smoke: 三模式選單無隱藏／無豆包／無 Gemini；四人 API 相容。
## Tags: SMOKE_NO_HIDDEN_MENU_OK SMOKE_FOUR_GEMINI_DOUBAO_OK SMOKE_CLASSIC_NO_HIDDEN_OK SMOKE_NO_DOUBAO_OK SMOKE_NO_GEMINI_OK
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	# --- SMOKE_NO_HIDDEN_MENU_OK + SMOKE_CLASSIC_NO_HIDDEN_OK ---
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	root.add_child(home)
	await process_frame
	await process_frame
	home.accounts.current_player = {"username": "smoke", "rating": 1000}
	home._refresh_setup_diff_options()
	home._refresh_four_diff_options()
	home._refresh_kam_diff_options()

	var classic: Array = []
	var classic_has_hidden := false
	for i in home._setup_diff.item_count:
		var ctx: String = home._setup_diff.get_item_text(i)
		classic.append(ctx)
		if ctx == "隱藏" or home._setup_diff.get_item_id(i) == 5:
			classic_has_hidden = true
	var want_classic := ["GPT", "Grok", "Sai"]
	if classic != want_classic or classic_has_hidden or "Gemini" in classic:
		push_error("FAIL classic menu %s hidden=%s" % [str(classic), classic_has_hidden])
		ok = false
	if home._setup_diff.get_selected_id() != 1:
		push_error("FAIL classic default not Grok")
		ok = false
	var classic_ids: Array = []
	for i in home._setup_diff.item_count:
		classic_ids.append(home._setup_diff.get_item_id(i))
	if classic_ids != [0, 1, 2]:
		push_error("FAIL classic ids %s" % str(classic_ids))
		ok = false
	if "豆包" in classic:
		push_error("FAIL classic still has 豆包"); ok = false
	if ok:
		print("SMOKE_CLASSIC_NO_HIDDEN_OK classic=", classic)

	var four: Array = []
	var four_has_hidden := false
	for i in home._four_setup_diff.item_count:
		var tx: String = home._four_setup_diff.get_item_text(i)
		four.append(tx)
		if tx == "隱藏" or home._four_setup_diff.get_item_id(i) == MangqiFourMatchSession.AiLevel.HIDDEN:
			four_has_hidden = true
	var want_four := ["GPT", "Grok", "超Sai"]
	if four != want_four or four_has_hidden or "Gemini" in four:
		push_error("FAIL four menu %s hidden=%s" % [str(four), four_has_hidden])
		ok = false
	var want_ids := [0, 1, 2]
	var got_ids: Array = []
	for i in home._four_setup_diff.item_count:
		got_ids.append(home._four_setup_diff.get_item_id(i))
	if got_ids != want_ids:
		push_error("FAIL four ids %s want %s" % [str(got_ids), str(want_ids)])
		ok = false
	if home._four_setup_diff.get_selected_id() != 1:
		push_error("FAIL four default not Grok")
		ok = false

	var kam: Array = []
	var kam_has_hidden := false
	for i in home._kam_setup_diff.item_count:
		var ktx: String = home._kam_setup_diff.get_item_text(i)
		kam.append(ktx)
		if ktx == "隱藏":
			kam_has_hidden = true
	if kam != ["GPT", "Grok", "Sai"] or kam_has_hidden:
		push_error("FAIL kam menu %s hidden=%s" % [str(kam), kam_has_hidden])
		ok = false
	if home._kam_setup_diff.get_selected_id() != 1:
		push_error("FAIL kam default not Grok")
		ok = false

	if ok:
		print("SMOKE_NO_HIDDEN_MENU_OK classic=", classic, " four=", four, " kam=", kam)
		print("SMOKE_NO_DOUBAO_OK menus_without_doubao")

	# --- SMOKE_FOUR_GEMINI_DOUBAO_OK ---
	if MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.GEMINI) != "Gemini":
		push_error("FAIL four label GEMINI"); ok = false
	if MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.DOUBAO) != "豆包":
		push_error("FAIL four label DOUBAO"); ok = false
	if MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.EASY) != "GPT":
		push_error("FAIL four label EASY"); ok = false
	if MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.HARD) != "超Sai":
		push_error("FAIL four label HARD"); ok = false
	if MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.MID) != "Grok":
		push_error("FAIL four label MID"); ok = false

	if MangqiEloCalculator.get_ai_virtual_rating(MangqiFourMatchSession.AiLevel.GEMINI) != 1200:
		push_error("FAIL Gemini Elo != 1200"); ok = false
	if MangqiEloCalculator.get_ai_virtual_rating(MangqiFourMatchSession.AiLevel.DOUBAO) != 900:
		push_error("FAIL Doubao Elo != 900"); ok = false

	if int(MangqiFourMatchSession.AiLevel.GEMINI) != int(MangqiMatchSession.AiLevel.GEMINI):
		push_error("FAIL GEMINI enum mismatch"); ok = false
	if int(MangqiFourMatchSession.AiLevel.DOUBAO) != int(MangqiMatchSession.AiLevel.DOUBAO):
		push_error("FAIL DOUBAO enum mismatch"); ok = false
	if int(MangqiFourMatchSession.AiLevel.HIDDEN) != int(MangqiMatchSession.AiLevel.HIDDEN):
		push_error("FAIL HIDDEN enum mismatch"); ok = false

	# GEMINI 下架：四人 API 相容映射 MID（無 _gemini 腦）
	var s_g := MangqiFourMatchSession.new()
	s_g.start_match(MangqiFourMatchSession.AiLevel.GEMINI, MangqiFourMatchSession.Mode.PVAI)
	var ai_g = s_g.get("_ai")
	if ai_g == null:
		push_error("FAIL GEMINI four _ai null"); ok = false
	elif ai_g.get("_gemini") != null:
		push_error("FAIL GEMINI should not hold MangqiGeminiAi after delist"); ok = false
	elif int(ai_g.level) != int(MangqiFourMatchSession.AiLevel.MID):
		push_error("FAIL GEMINI four should remap level to MID got %s" % str(ai_g.level)); ok = false
	else:
		var mv_g: MangqiMove = ai_g.choose_move(s_g.rules)
		if mv_g == null:
			push_error("FAIL GEMINI→MID choose_move null"); ok = false

	var s_d := MangqiFourMatchSession.new()
	s_d.start_match(MangqiFourMatchSession.AiLevel.DOUBAO, MangqiFourMatchSession.Mode.PVAI)
	var ai_d = s_d.get("_ai")
	if ai_d == null:
		push_error("FAIL DOUBAO four _ai null"); ok = false
	elif not (ai_d.get("_doubao") is MangqiDoubaoAi):
		push_error("FAIL DOUBAO not holding MangqiDoubaoAi got %s" % str(ai_d.get("_doubao")))
		ok = false
	else:
		var mv_d: MangqiMove = ai_d.choose_move(s_d.rules)
		if mv_d == null:
			push_error("FAIL DOUBAO choose_move null"); ok = false
		else:
			var legal_d: Array = s_d.rules.get_legal_moves()
			var in_legal_d := false
			for lm2 in legal_d:
				if lm2 == null:
					continue
				if (
					int(lm2.from_x) == int(mv_d.from_x)
					and int(lm2.from_y) == int(mv_d.from_y)
					and int(lm2.to_x) == int(mv_d.to_x)
					and int(lm2.to_y) == int(mv_d.to_y)
					and bool(lm2.is_flip) == bool(mv_d.is_flip)
				):
					in_legal_d = true
					break
			if not in_legal_d:
				push_error("FAIL DOUBAO move not in half-legal"); ok = false

	# HIDDEN API still Sai (compat), not in UI
	var s_h := MangqiFourMatchSession.new()
	s_h.start_match(MangqiFourMatchSession.AiLevel.HIDDEN, MangqiFourMatchSession.Mode.PVAI)
	var ai_h = s_h.get("_ai")
	if ai_h == null or not (ai_h.get("_sai") is MangqiSaiAi):
		push_error("FAIL HIDDEN API should still hold Sai"); ok = false

	if ok:
		print("SMOKE_FOUR_GEMINI_DOUBAO_OK gemini_mapped_mid doubao_api elo=1200/900")
		print("SMOKE_NO_GEMINI_OK")
		print("SMOKE_NO_HIDDEN_FOUR_GEMINI_ALL_OK")
		quit(0)
	else:
		print("SMOKE_NO_HIDDEN_FOUR_GEMINI_FAIL")
		quit(1)
