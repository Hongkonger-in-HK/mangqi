## Smoke: RR V2 Elo remap + default difficulty = Grok (MID).
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true
	# --- ELO_BY_WR_OK ---
	var want := {
		MangqiMatchSession.AiLevel.MID: 1600,
		MangqiMatchSession.AiLevel.EASY: 1400,
		MangqiMatchSession.AiLevel.HIDDEN: 1500,
		MangqiMatchSession.AiLevel.GEMINI: 1200,
		MangqiMatchSession.AiLevel.HARD: 1100,
		MangqiMatchSession.AiLevel.DOUBAO: 900,
	}
	if MangqiEloCalculator.AI_MID_RATING != 1600 \
			or MangqiEloCalculator.AI_EASY_RATING != 1400 \
			or MangqiEloCalculator.AI_HIDDEN_RATING != 1500 \
			or MangqiEloCalculator.AI_GEMINI_RATING != 1200 \
			or MangqiEloCalculator.AI_HARD_RATING != 1100 \
			or MangqiEloCalculator.AI_DOUBAO_RATING != 900:
		push_error("FAIL: AI_*_RATING consts mismatch")
		ok = false
	for lv in want.keys():
		var got: int = MangqiEloCalculator.get_ai_virtual_rating(lv)
		if got != int(want[lv]):
			push_error("FAIL: level %s rating %d want %d" % [str(lv), got, int(want[lv])])
			ok = false
	if not MangqiMatchSession.is_hidden_unlocked(1499) or not MangqiMatchSession.is_hidden_unlocked(0):
		push_error("FAIL: Hidden should be free-unlocked")
		ok = false
	if ok:
		print("ELO_BY_WR_OK mid=1600 easy=1400 hidden=1500 gemini=1200 hard=1100 doubao=900 unlock=free")

	# --- DEFAULT_GROK_OK ---
	var ms := MangqiMatchSession.new()
	if ms.ai_level != MangqiMatchSession.AiLevel.MID:
		push_error("FAIL: classic session default != MID")
		ok = false
	var fs := MangqiFourMatchSession.new()
	if fs.ai_level != MangqiFourMatchSession.AiLevel.MID:
		push_error("FAIL: four session default != MID")
		ok = false
	fs.start_match()
	if fs.ai_level != MangqiFourMatchSession.AiLevel.MID:
		push_error("FAIL: four start_match() default != MID")
		ok = false
	var ks := MangqiKamSession.new()
	if ks.ai_level != MangqiKamSession.AiLevel.MID:
		push_error("FAIL: kam session default != MID")
		ok = false
	ks.start()
	if ks.ai_level != MangqiKamSession.AiLevel.MID:
		push_error("FAIL: kam start() default != MID")
		ok = false
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.MID) != "Grok":
		push_error("FAIL: MID label != Grok")
		ok = false

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	root.add_child(home)
	await process_frame
	await process_frame
	home.accounts.current_player = {"username": "elo_def", "rating": 1000}
	home._refresh_setup_diff_options()
	if home._setup_diff == null or home._setup_diff.get_selected_id() != 1 \
			or home._setup_diff.get_item_text(home._setup_diff.selected) != "Grok":
		push_error("FAIL: classic setup default not Grok id=%s" % [
			home._setup_diff.get_selected_id() if home._setup_diff else "null"])
		ok = false
	else:
		print("CLASSIC_DIFF_DEFAULT_GROK ok")
	if home._four_setup_diff == null or home._four_setup_diff.get_selected_id() != 1 \
			or home._four_setup_diff.get_item_text(home._four_setup_diff.selected) != "Grok":
		push_error("FAIL: four setup default not Grok")
		ok = false
	else:
		print("FOUR_DIFF_DEFAULT_GROK ok")
	if home._kam_setup_diff == null or home._kam_setup_diff.get_selected_id() != 1 \
			or home._kam_setup_diff.get_item_text(home._kam_setup_diff.selected) != "Grok":
		push_error("FAIL: kam setup default not Grok")
		ok = false
	else:
		print("KAM_DIFF_DEFAULT_GROK ok")
	if home._four_cast_level != MangqiFourMatchSession.AiLevel.MID:
		push_error("FAIL: four_cast_level default != MID")
		ok = false
	if ok:
		print("DEFAULT_GROK_OK")
		print("SMOKE_ELO_DEFAULT_OK")
	else:
		print("SMOKE_ELO_DEFAULT_FAIL")
	quit(0 if ok else 1)
