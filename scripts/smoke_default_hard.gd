## Legacy name: default difficulty is now Grok/MID (was HARD). Delegates to smoke_elo_default checks.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true
	var ms := MangqiMatchSession.new()
	if ms.ai_level != MangqiMatchSession.AiLevel.MID:
		push_error("classic session default ai_level != MID"); ok = false
	var fs := MangqiFourMatchSession.new()
	if fs.ai_level != MangqiFourMatchSession.AiLevel.MID:
		push_error("four session default ai_level != MID"); ok = false
	fs.start_match()
	if fs.ai_level != MangqiFourMatchSession.AiLevel.MID:
		push_error("four start_match() default != MID"); ok = false
	var ks := MangqiKamSession.new()
	if ks.ai_level != MangqiKamSession.AiLevel.MID:
		push_error("kam session default ai_level != MID"); ok = false
	ks.start()
	if ks.ai_level != MangqiKamSession.AiLevel.MID:
		push_error("kam start() default != MID"); ok = false
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	root.add_child(home)
	await process_frame
	await process_frame
	if home._setup_diff == null or home._setup_diff.get_selected_id() != 1:
		push_error("classic setup diff selected_id=%s want 1(MID/Grok)" % [
			home._setup_diff.get_selected_id() if home._setup_diff else "null"]); ok = false
	else:
		print("CLASSIC_DIFF_DEFAULT_GROK ok text=", home._setup_diff.get_item_text(home._setup_diff.selected))
	if home._four_setup_diff == null or home._four_setup_diff.get_selected_id() != 1:
		push_error("four setup diff selected_id want 1"); ok = false
	else:
		print("FOUR_DIFF_DEFAULT_GROK ok text=", home._four_setup_diff.get_item_text(home._four_setup_diff.selected))
	if home._kam_setup_diff == null or home._kam_setup_diff.get_selected_id() != 1:
		push_error("kam setup diff selected_id want 1"); ok = false
	else:
		print("KAM_DIFF_DEFAULT_GROK ok text=", home._kam_setup_diff.get_item_text(home._kam_setup_diff.selected))
	if home._four_cast_level != MangqiFourMatchSession.AiLevel.MID:
		push_error("four_cast_level default != MID"); ok = false
	if ok:
		print("SMOKE_DEFAULT_HARD_OK")  # legacy tag retained
		print("SMOKE_ELO_DEFAULT_OK")
	else:
		print("SMOKE_DEFAULT_HARD_FAIL")
	quit(0 if ok else 1)
