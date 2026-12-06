## Smoke: classic setup UI = GPT/Grok/Sai（無難度1–5／Gemini／隱藏／豆包）.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var h: Script = load("res://scripts/ui/home_ui.gd")
	var node: Control = h.new()
	get_root().add_child(node)
	await process_frame
	await process_frame
	if node.accounts == null:
		push_error("FAIL: accounts null after ready")
		print("SMOKE_LOAD_UI_FAIL")
		quit(1)
		return
	node.accounts.current_player = {"username": "T", "rating": 1600}
	node._refresh_setup_diff_options()
	var has_hidden_hi := false
	var has_gemini := false
	var has_doubao := false
	var texts_hi: Array = []
	for i in node._setup_diff.item_count:
		var iid: int = node._setup_diff.get_item_id(i)
		var tx: String = node._setup_diff.get_item_text(i)
		texts_hi.append(tx)
		if iid == 5 or tx == "隱藏":
			has_hidden_hi = true
		if tx == "Gemini" or iid == 3:
			has_gemini = true
		if tx == "豆包" or iid == 4:
			has_doubao = true
	node.accounts.current_player = {"username": "T", "rating": 1200}
	node._refresh_setup_diff_options()
	var has_hidden_lo := false
	var gemini_lo := false
	var doubao_lo := false
	var texts_lo: Array = []
	for i in node._setup_diff.item_count:
		var iid2: int = node._setup_diff.get_item_id(i)
		var tx2: String = node._setup_diff.get_item_text(i)
		texts_lo.append(tx2)
		if iid2 == 5 or tx2 == "隱藏":
			has_hidden_lo = true
		if tx2 == "Gemini" or iid2 == 3:
			gemini_lo = true
		if tx2 == "豆包" or iid2 == 4:
			doubao_lo = true
	var want := ["GPT", "Grok", "Sai"]
	if has_hidden_hi or has_hidden_lo or has_gemini or gemini_lo or has_doubao or doubao_lo or texts_hi != want or texts_lo != want:
		push_error("FAIL classic 3-tier no-diff1-5/gemini/hidden/doubao hi=%s lo=%s g=%s/%s d=%s/%s" % [str(texts_hi), str(texts_lo), has_gemini, gemini_lo, has_doubao, doubao_lo])
		print("SMOKE_LOAD_UI_FAIL")
		quit(1)
		return
	print("SMOKE_LOAD_UI_OK classic=", want, " no 難度1–5 Gemini 隱藏 豆包")
	print("SMOKE_NO_DOUBAO_OK")
	print("SMOKE_NO_GEMINI_OK")
	print("SMOKE_CLASSIC_THREE_DIFF_OK")
	quit(0)
