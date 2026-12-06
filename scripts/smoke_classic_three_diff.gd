## Smoke: classic menu exactly GPT／Grok／Sai. SMOKE_CLASSIC_THREE_DIFF_OK
## Docs/AI_PATCH_WEB_THREE_DIFF_20261102.md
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
	home._refresh_four_diff_options()
	home._refresh_kam_diff_options()
	var want := ["GPT", "Grok", "Sai"]
	var classic: Array = []
	for i in home._setup_diff.item_count:
		classic.append(home._setup_diff.get_item_text(i))
		if str(home._setup_diff.get_item_text(i)).begins_with("難度"):
			push_error("FAIL classic still shows 難度"); ok = false
	if classic != want:
		push_error("FAIL classic menu %s want %s" % [str(classic), str(want)]); ok = false
	if home._setup_diff.get_selected_id() != 1:
		push_error("FAIL classic default not Grok"); ok = false
	var want_four := ["GPT", "Grok", "超Sai"]
	var four: Array = []
	for i in home._four_setup_diff.item_count:
		four.append(home._four_setup_diff.get_item_text(i))
	if four != want_four:
		push_error("FAIL four menu %s" % str(four)); ok = false
	if home._four_setup_diff.get_selected_id() != 1:
		push_error("FAIL four default not Grok"); ok = false
	var kam: Array = []
	for i in home._kam_setup_diff.item_count:
		kam.append(home._kam_setup_diff.get_item_text(i))
	if kam != want:
		push_error("FAIL kam menu %s" % str(kam)); ok = false
	if home._kam_setup_diff.get_selected_id() != 1:
		push_error("FAIL kam default not Grok"); ok = false
	# Internal／RR：DIFF5 API 仍 Scaled
	var sess := MangqiMatchSession.new()
	sess.start_match(MangqiMatchSession.AiLevel.DIFF5, MangqiMatchSession.Mode.PVAI)
	if not (sess.get("_ai") is MangqiScaledAi):
		push_error("FAIL DIFF5 API must still be Scaled"); ok = false
	# Sai handoff 仍 V8＋禁長捉（進 Web 包）
	var f := FileAccess.open("res://scripts/ai/sai_ai.gd", FileAccess.READ)
	var src: String = f.get_as_text()
	f.close()
	if "_scaled5.sai_v8_legacy = true" not in src or "_scaled5.chase_ref" not in src:
		push_error("FAIL Sai V8+chase not in sai_ai"); ok = false
	if ok:
		print("SMOKE_CLASSIC_THREE_DIFF_OK classic=", classic, " four=", four, " kam=", kam)
		quit(0)
	else:
		print("SMOKE_CLASSIC_THREE_DIFF_FAIL")
		quit(1)
