## Smoke: Gemini removed from classic／four menus. SMOKE_NO_GEMINI_OK
## Docs/AI_PATCH_DEL_GEMINI_20261101.md — enum GEMINI 相容映射 Grok(Mid).
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true
	var h: Script = load("res://scripts/ui/home_ui.gd")
	var node: Control = h.new()
	get_root().add_child(node)
	await process_frame
	await process_frame
	node.accounts.current_player = {"username": "smoke", "rating": 1000}

	node._refresh_setup_diff_options()
	var classic: Array = []
	for i in node._setup_diff.item_count:
		classic.append(node._setup_diff.get_item_text(i))
	var want_c := ["GPT", "Grok", "Sai"]
	if classic != want_c:
		push_error("FAIL classic menu %s" % str(classic)); ok = false
	if "Gemini" in classic:
		push_error("FAIL classic still has Gemini"); ok = false
	if node._setup_diff.get_selected_id() != 1:
		push_error("FAIL classic default not Grok"); ok = false

	node._refresh_four_diff_options()
	var four: Array = []
	for i in node._four_setup_diff.item_count:
		four.append(node._four_setup_diff.get_item_text(i))
	var want_f := ["GPT", "Grok", "超Sai"]
	if four != want_f:
		push_error("FAIL four menu %s" % str(four)); ok = false
	if "Gemini" in four:
		push_error("FAIL four still has Gemini"); ok = false

	# enum compat → Mid
	var sess := MangqiMatchSession.new()
	sess.start_match(MangqiMatchSession.AiLevel.GEMINI, MangqiMatchSession.Mode.PVAI)
	var ai = sess.get("_ai")
	if ai == null or not (ai is MangqiMidAi):
		push_error("FAIL GEMINI should map to Mid got %s" % str(ai)); ok = false
	else:
		print("GEMINI_ENUM_MAPS_TO_MID_OK")

	# label may still say Gemini for docs/elo; UI must not show it
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.GEMINI) != "Gemini":
		push_error("FAIL label keep Gemini for compat"); ok = false

	if ok:
		print("SMOKE_NO_GEMINI_OK classic=", want_c, " four=", want_f)
		quit(0)
	else:
		print("SMOKE_NO_GEMINI_FAIL")
		quit(1)
