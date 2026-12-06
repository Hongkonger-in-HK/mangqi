## Smoke: remove independent Grok; Mid UI label = Grok.
## Tags: GROK_REMOVED_OK MID_LABEL_GROK_OK GROK_UI_ONE_OK SMOKE_RENAME_GROK_OK
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	# GROK_REMOVED_OK: enum has no GROK; Elo 7 no longer 1600; session MID → MidAi @AI_MID_RATING
	var has_grok_enum := false
	for k in MangqiMatchSession.AiLevel.keys():
		if str(k) == "GROK":
			has_grok_enum = true
			break
	if has_grok_enum:
		push_error("FAIL: AiLevel.GROK still present")
		ok = false
	var s_m := MangqiMatchSession.new()
	s_m.start_match(MangqiMatchSession.AiLevel.MID, MangqiMatchSession.Mode.PVAI)
	if not (s_m.get("_ai") is MangqiMidAi):
		push_error("FAIL: MID not MangqiMidAi")
		ok = false
	elif MangqiEloCalculator.get_ai_virtual_rating(MangqiMatchSession.AiLevel.MID) != MangqiEloCalculator.AI_MID_RATING:
		push_error("FAIL: Mid Elo != AI_MID_RATING")
		ok = false
	elif MangqiEloCalculator.get_ai_virtual_rating(7) != MangqiEloCalculator.AI_MID_RATING:
		# orphan ids fall through to MID (no dedicated GROK rating)
		push_error("FAIL: orphan level 7 should fall through to AI_MID_RATING")
		ok = false
	else:
		print("GROK_REMOVED_OK enum_no_GROK mid=MangqiMidAi elo=%d" % MangqiEloCalculator.AI_MID_RATING)

	# MID_LABEL_GROK_OK
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.MID) != "Grok":
		push_error("FAIL: difficulty_label(MID) != Grok got %s" % MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.MID))
		ok = false
	elif s_m.ai_level_label() != "Grok":
		push_error("FAIL: session label != Grok")
		ok = false
	elif MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.MID) != "Grok":
		push_error("FAIL: four MID label != Grok")
		ok = false
	elif MangqiKamSession.difficulty_label(MangqiKamSession.AiLevel.MID) != "Grok":
		push_error("FAIL: kam MID label != Grok")
		ok = false
	else:
		print("MID_LABEL_GROK_OK classic/four/kam")

	# GROK_UI_ONE_OK: dropdown exactly one Grok (= mid id 1); no second Grok
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	root.add_child(home)
	await process_frame
	await process_frame
	home.accounts.current_player = {"username": "r", "rating": 1000}
	home._refresh_setup_diff_options()
	var texts: Array = []
	var mid_is_grok := false
	for i in home._setup_diff.item_count:
		var tx: String = home._setup_diff.get_item_text(i)
		texts.append(tx)
		if home._setup_diff.get_item_id(i) == 1 and tx == "Grok":
			mid_is_grok = true
	if texts != ["GPT", "Grok", "Sai", "Gemini", "難度1", "難度2", "難度3", "難度4", "難度5"]:
		push_error("FAIL: free menu %s" % str(texts))
		ok = false
	elif not mid_is_grok or texts.count("Grok") != 1:
		push_error("FAIL: not exactly one Grok at mid texts=%s" % str(texts))
		ok = false
	else:
		print("GROK_UI_ONE_OK free=", texts)

	home.accounts.current_player = {"username": "r", "rating": 1600}
	home._refresh_setup_diff_options()
	var texts2: Array = []
	for i in home._setup_diff.item_count:
		texts2.append(home._setup_diff.get_item_text(i))
	if texts2 != ["GPT", "Grok", "Sai", "Gemini", "難度1", "難度2", "難度3", "難度4", "難度5"]:
		push_error("FAIL: high-rating menu %s" % str(texts2))
		ok = false
	elif texts2.count("Grok") != 1:
		push_error("FAIL: two Grok unlocked %s" % str(texts2))
		ok = false
	else:
		print("GROK_UI_ONE_OK high=", texts2)

	home.queue_free()

	if ok:
		print("SMOKE_RENAME_GROK_OK")
		quit(0)
	else:
		print("SMOKE_RENAME_GROK_FAIL")
		quit(1)
