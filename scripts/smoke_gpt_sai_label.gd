## Smoke: GPT／Sai labels + Hidden API→Sai (UI 無隱藏).
## Tags: SMOKE_GPT_SAI_LABEL_OK SMOKE_HIDDEN_SAI_FREE_OK
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	# --- SMOKE_GPT_SAI_LABEL_OK ---
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.EASY) != "GPT":
		push_error("FAIL classic EASY!=GPT"); ok = false
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.HARD) != "Sai":
		push_error("FAIL classic HARD!=Sai"); ok = false
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.MID) != "Grok":
		push_error("FAIL classic MID!=Grok"); ok = false
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.GEMINI) != "Gemini":
		push_error("FAIL classic GEMINI"); ok = false
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.DOUBAO) != "豆包":
		push_error("FAIL classic DOUBAO"); ok = false
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.HIDDEN) != "隱藏":
		push_error("FAIL classic HIDDEN label"); ok = false
	if MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.EASY) != "GPT":
		push_error("FAIL four EASY!=GPT"); ok = false
	if MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.HARD) != "超Sai":
		push_error("FAIL four HARD!=超Sai"); ok = false
	if MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.MID) != "Grok":
		push_error("FAIL four MID!=Grok"); ok = false
	if MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.GEMINI) != "Gemini":
		push_error("FAIL four GEMINI"); ok = false
	if MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.DOUBAO) != "豆包":
		push_error("FAIL four DOUBAO"); ok = false
	if MangqiKamSession.difficulty_label(MangqiKamSession.AiLevel.EASY) != "GPT":
		push_error("FAIL kam EASY!=GPT"); ok = false
	if MangqiKamSession.difficulty_label(MangqiKamSession.AiLevel.HARD) != "Sai":
		push_error("FAIL kam HARD!=Sai"); ok = false
	if MangqiKamSession.difficulty_label(MangqiKamSession.AiLevel.MID) != "Grok":
		push_error("FAIL kam MID!=Grok"); ok = false
	if MangqiKamSession.difficulty_label(MangqiKamSession.AiLevel.HIDDEN) != "隱藏":
		push_error("FAIL kam HIDDEN label"); ok = false

	var ms := MangqiMatchSession.new()
	if ms.ai_level != MangqiMatchSession.AiLevel.MID:
		push_error("FAIL default != MID/Grok"); ok = false
	var s_h := MangqiMatchSession.new()
	s_h.start_match(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVAI)
	if not (s_h.get("_ai") is MangqiSaiAi):
		push_error("FAIL HARD not MangqiSaiAi"); ok = false
	var s_e := MangqiMatchSession.new()
	s_e.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	if not (s_e.get("_ai") is MangqiEasyAi):
		push_error("FAIL EASY not MangqiEasyAi"); ok = false
	if ok:
		print("SMOKE_GPT_SAI_LABEL_OK")

	# --- SMOKE_HIDDEN_SAI_FREE_OK ---
	# UI 三模式皆無「隱藏」；此標籤僅驗 API：start_match(HIDDEN)＝Sai、Elo 不變、解鎖常數仍 true
	if not MangqiMatchSession.is_hidden_unlocked(0) or not MangqiMatchSession.is_hidden_unlocked(1499):
		push_error("FAIL is_hidden_unlocked should be free"); ok = false
	if not MangqiFourMatchSession.is_hidden_unlocked(0):
		push_error("FAIL four unlock free"); ok = false
	var s_hid := MangqiMatchSession.new()
	s_hid.start_match(MangqiMatchSession.AiLevel.HIDDEN, MangqiMatchSession.Mode.PVAI)
	if not (s_hid.get("_ai") is MangqiSaiAi):
		push_error("FAIL HIDDEN must be MangqiSaiAi got %s" % str(s_hid.get("_ai")))
		ok = false
	if s_hid.get("_ai") is MangqiHiddenAi:
		push_error("FAIL HIDDEN must NOT be MangqiHiddenAi"); ok = false
	if MangqiEloCalculator.get_ai_virtual_rating(MangqiMatchSession.AiLevel.HIDDEN) != 1500:
		push_error("FAIL Hidden Elo changed"); ok = false

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	root.add_child(home)
	await process_frame
	await process_frame
	home.accounts.current_player = {"username": "low", "rating": 1000}
	home._refresh_setup_diff_options()
	home._refresh_four_diff_options()
	home._refresh_kam_diff_options()
	var classic: Array = []
	var has_hidden_classic := false
	for i in home._setup_diff.item_count:
		var tx: String = home._setup_diff.get_item_text(i)
		classic.append(tx)
		if tx == "隱藏" or home._setup_diff.get_item_id(i) == 5:
			has_hidden_classic = true
	var want_classic := ["GPT", "Grok", "Sai"]
	if classic != want_classic or has_hidden_classic or "豆包" in classic or "Gemini" in classic:
		push_error("FAIL classic menu must be 8-tier no Gemini/隱藏/豆包 got %s" % str(classic)); ok = false
	if home._setup_diff.get_selected_id() != 1:
		push_error("FAIL classic default not Grok"); ok = false
	var four: Array = []
	var has_hidden_four := false
	for i in home._four_setup_diff.item_count:
		four.append(home._four_setup_diff.get_item_text(i))
		if home._four_setup_diff.get_item_text(i) == "隱藏":
			has_hidden_four = true
	if four != ["GPT", "Grok", "超Sai"] or has_hidden_four or "豆包" in four or "Gemini" in four:
		push_error("FAIL four menu %s" % str(four)); ok = false
	var kam: Array = []
	var has_hidden_kam := false
	for i in home._kam_setup_diff.item_count:
		kam.append(home._kam_setup_diff.get_item_text(i))
		if home._kam_setup_diff.get_item_text(i) == "隱藏":
			has_hidden_kam = true
	if kam != ["GPT", "Grok", "Sai"] or has_hidden_kam:
		push_error("FAIL kam menu %s" % str(kam)); ok = false
	if home._setup_hidden_hint != null and str(home._setup_hidden_hint.text).strip_edges() != "":
		push_error("FAIL hidden hint should be empty got '%s'" % home._setup_hidden_hint.text); ok = false

	if ok:
		print("SMOKE_HIDDEN_SAI_FREE_OK api_HIDDEN=Sai ui_no_hidden")
		print("SMOKE_GPT_SAI_LABEL_ALL_OK")
		quit(0)
	else:
		print("SMOKE_GPT_SAI_LABEL_FAIL")
		quit(1)
