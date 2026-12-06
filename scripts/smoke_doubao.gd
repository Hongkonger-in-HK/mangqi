## Smoke: classic 豆包 V2（盲棋大師 depth=4）— Docs/DOUBAO_AI_SPEC.md 驗收標籤。
extends SceneTree

func _init() -> void:
	var ok := true

	# --- BASE ---
	if int(MangqiDoubaoAi.BASE_PIECE_VALUES[MangqiPiece.Type.GENERAL]) != 100:
		push_error("FAIL: BASE GENERAL"); ok = false
	if int(MangqiDoubaoAi.BASE_PIECE_VALUES[MangqiPiece.Type.CHARIOT]) != 32:
		push_error("FAIL: BASE CHARIOT"); ok = false
	if int(MangqiDoubaoAi.BASE_PIECE_VALUES[MangqiPiece.Type.HORSE]) != 24:
		push_error("FAIL: BASE HORSE"); ok = false
	if int(MangqiDoubaoAi.BASE_PIECE_VALUES[MangqiPiece.Type.CANNON]) != 12:
		push_error("FAIL: BASE CANNON"); ok = false
	if int(MangqiDoubaoAi.BASE_PIECE_VALUES[MangqiPiece.Type.ADVISOR]) != 8:
		push_error("FAIL: BASE ADVISOR"); ok = false
	if int(MangqiDoubaoAi.BASE_PIECE_VALUES[MangqiPiece.Type.ELEPHANT]) != 5:
		push_error("FAIL: BASE ELEPHANT"); ok = false
	if int(MangqiDoubaoAi.BASE_PIECE_VALUES[MangqiPiece.Type.SOLDIER]) != 3:
		push_error("FAIL: BASE SOLDIER"); ok = false
	if MangqiDoubaoAi.DEFAULT_DEPTH != 4:
		push_error("FAIL: DEFAULT_DEPTH != 4"); ok = false
	if ok:
		print("DOUBAO_V2_BASE_OK")

	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var db := MangqiDoubaoAi.new(rng)

	# --- EVAL：卒近敵將 +40、敵卒威脅 −80、車開闊 +15 ---
	var b_eval := MangqiBoard.new()
	b_eval.clear()
	b_eval.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b_eval.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b_eval.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	# 紅卒距黑將 manhattan=1 ≤3 → +40
	var near: int = db.evaluate(b_eval)
	b_eval.set_piece(4, 1, null)
	b_eval.set_piece(1, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var far: int = db.evaluate(b_eval)
	if near - far < 30:
		push_error("FAIL: soldier-near-gen bonus weak delta=%d" % (near - far))
		ok = false
	# 敵卒距本將 ≤2 → −80
	var b_th := MangqiBoard.new()
	b_th.clear()
	b_th.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b_th.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b_th.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	var base_th: int = db.evaluate(b_th)
	b_th.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	var threat: int = db.evaluate(b_th)
	if base_th - threat < 70:
		push_error("FAIL: enemy-soldier threat weak delta=%d" % (base_th - threat))
		ok = false
	else:
		print("DOUBAO_V2_EVAL_OK near_delta=%d threat_delta=%d" % [near - far, base_th - threat])

	# --- DEPTH4 ---
	if db._search_depth != 4:
		push_error("FAIL: _search_depth != 4"); ok = false
	var open_board := MangqiBoard.new()
	open_board.setup_initial(rng)
	var d_open: int = db._adaptive_depth(open_board)
	# 開局多暗、明子少 → 通常 ≤8 明？開局全暗 revealed=0 ≤8 → depth 5
	if d_open != 5:
		push_error("FAIL: opening adaptive want 5 (revealed≤8) got %d" % d_open)
		ok = false
	var b_mid := MangqiBoard.new()
	b_mid.clear()
	# 12 明子 → depth 4
	for i in 6:
		b_mid.set_piece(i, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
		b_mid.set_piece(i, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	b_mid.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b_mid.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	var d_mid: int = db._adaptive_depth(b_mid)
	if d_mid != 4:
		push_error("FAIL: mid adaptive want 4 got %d" % d_mid)
		ok = false
	else:
		print("DOUBAO_V2_DEPTH4_OK open=%d mid=%d" % [d_open, d_mid])

	# --- A* ---
	var b_as := MangqiBoard.new()
	b_as.clear()
	b_as.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b_as.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b_as.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	var nxt = db.astar_soldier_next_step(b_as, 1, 1, Vector2i(5, 1), MangqiPiece.ColorSide.RED)
	if nxt == null:
		push_error("FAIL: A* returned null"); ok = false
	else:
		var closer: bool = (absi(nxt.x - 5) + absi(nxt.y - 1)) < (absi(1 - 5) + absi(1 - 1))
		if not closer and not (nxt.x == 2 and nxt.y == 1):
			push_error("FAIL: A* step not toward goal got %d,%d" % [nxt.x, nxt.y])
			ok = false
		else:
			print("DOUBAO_V2_ASTAR_OK next=%d,%d" % [nxt.x, nxt.y])

	# --- PRIO1 卒吃將 ---
	var b1 := MangqiBoard.new()
	b1.clear()
	b1.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b1.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	var m1: MangqiMove = db.choose_move(b1, MangqiPiece.ColorSide.RED, null)
	if m1 == null or not m1.is_capture or m1.from_x != 2 or m1.from_y != 1 or m1.to_x != 3 or m1.to_y != 1:
		push_error("FAIL: prio1 soldier-eat-general got %s" % _fmt(m1))
		ok = false
	else:
		print("DOUBAO_V2_PRIO_OK soldier eats general")

	# --- NO_GEN_INSTANT：吃將後評估非終局勝（敵方仍有子）---
	var b_ng := MangqiBoard.new()
	b_ng.clear()
	b_ng.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b_ng.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	# 黑無將、仍有卒
	b_ng.set_piece(6, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	b_ng.set_piece(7, 2, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	var ev_ng: int = db.evaluate(b_ng)
	if ev_ng >= 99999 or ev_ng <= -99999:
		push_error("FAIL: no-gen should NOT be terminal win/loss got %d" % ev_ng)
		ok = false
	else:
		print("DOUBAO_V2_NO_GEN_INSTANT_OK ev=%d" % ev_ng)

	# Label / Elo
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.DOUBAO) != "豆包":
		push_error("FAIL: difficulty_label(DOUBAO) != 豆包"); ok = false
	if MangqiEloCalculator.get_ai_virtual_rating(MangqiMatchSession.AiLevel.DOUBAO) != 900:
		push_error("FAIL: Doubao Elo != 900"); ok = false
	if MangqiEloCalculator.AI_DOUBAO_RATING != 900:
		push_error("FAIL: AI_DOUBAO_RATING const"); ok = false

	# Session
	var session := MangqiMatchSession.new()
	session.start_match(MangqiMatchSession.AiLevel.DOUBAO, MangqiMatchSession.Mode.PVAI)
	if session.ai_level != MangqiMatchSession.AiLevel.DOUBAO:
		push_error("FAIL: ai_level not DOUBAO"); ok = false
	if session.ai_level_label() != "豆包":
		push_error("FAIL: ai_level_label=%s" % session.ai_level_label()); ok = false
	if session.black_rating != 900:
		push_error("FAIL: black_rating=%d" % session.black_rating); ok = false
	var ai = session.get("_ai")
	if ai == null or not (ai is MangqiDoubaoAi):
		push_error("FAIL: _ai is not MangqiDoubaoAi"); ok = false
	else:
		print("DOUBAO_V2_SESSION_OK instance=MangqiDoubaoAi label=豆包 elo=900")

	# Opening flip
	var open_move: MangqiMove = db.choose_move(open_board, MangqiPiece.ColorSide.RED, null)
	if open_move == null or not open_move.is_flip:
		push_error("FAIL: opening should flip got %s" % _fmt(open_move)); ok = false
	else:
		print("DOUBAO_V2_OPENING_FLIP_OK")

	# Chase arg
	var chase := MangqiChaseDelay.new()
	chase.warning_count = 2
	var m4: MangqiMove = db.choose_move(b1, MangqiPiece.ColorSide.RED, chase)
	if m4 == null:
		push_error("FAIL: choose_move with chase null"); ok = false

	call_deferred("_ui_check", ok)

func _ui_check(ok: bool) -> void:
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	root.add_child(home)
	await process_frame
	await process_frame
	home.accounts.current_player = {"username": "d", "rating": 1000}
	home._refresh_setup_diff_options()
	var texts: Array = []
	var has_g := false
	var has_d := false
	var has_mid_grok := false
	var has_h := false
	for i in home._setup_diff.item_count:
		var t: String = home._setup_diff.get_item_text(i)
		texts.append(t)
		var iid: int = home._setup_diff.get_item_id(i)
		if iid == 1 and t == "Grok":
			has_mid_grok = true
		if iid == 3:
			has_g = true
		if iid == 4:
			has_d = true
		if iid == 5:
			has_h = true
	if not has_g or not has_d or not has_mid_grok:
		push_error("FAIL: Gemini/豆包/Grok(mid) missing texts=%s" % str(texts)); ok = false
	if texts.count("Grok") != 1:
		push_error("FAIL: expected exactly one Grok texts=%s" % str(texts)); ok = false
	if not has_h:
		push_error("FAIL: Hidden should be free at 1000"); ok = false
	elif texts != ["GPT", "Grok", "Sai", "Gemini", "豆包", "隱藏"]:
		push_error("FAIL: free texts %s" % str(texts)); ok = false
	else:
		print("DOUBAO_V2_UI_OK texts=", texts)

	home.accounts.current_player = {"username": "d", "rating": 1600}
	home._refresh_setup_diff_options()
	var texts2: Array = []
	for i in home._setup_diff.item_count:
		texts2.append(home._setup_diff.get_item_text(i))
	if texts2 != ["GPT", "Grok", "Sai", "Gemini", "豆包", "隱藏"]:
		push_error("FAIL: high-rating texts %s" % str(texts2)); ok = false

	# Regression: Grok(mid) / Gemini / Sai(高) / easy / hidden
	var s_e := MangqiMatchSession.new()
	s_e.start_match(MangqiMatchSession.AiLevel.EASY)
	var s_m := MangqiMatchSession.new()
	s_m.start_match(MangqiMatchSession.AiLevel.MID)
	var s_h := MangqiMatchSession.new()
	s_h.start_match(MangqiMatchSession.AiLevel.HARD)
	var s_g := MangqiMatchSession.new()
	s_g.start_match(MangqiMatchSession.AiLevel.GEMINI)
	var s_hid := MangqiMatchSession.new()
	s_hid.start_match(MangqiMatchSession.AiLevel.HIDDEN)
	if not (s_e.get("_ai") is MangqiEasyAi):
		push_error("FAIL: EASY regression"); ok = false
	if not (s_m.get("_ai") is MangqiMidAi):
		push_error("FAIL: MID/Grok regression"); ok = false
	if not (s_h.get("_ai") is MangqiSaiAi):
		push_error("FAIL: HARD should still be Sai"); ok = false
	if not (s_g.get("_ai") is MangqiGeminiAi):
		push_error("FAIL: GEMINI regression"); ok = false
	if not (s_hid.get("_ai") is MangqiSaiAi):
		push_error("FAIL: HIDDEN should be Sai"); ok = false
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.MID) != "Grok":
		push_error("FAIL: MID label not Grok"); ok = false
	else:
		print("DOUBAO_V2_REGRESSION_OK easy/Grok(mid)/Sai/gemini/hidden")

	if ok:
		print("SMOKE_DOUBAO_V2_OK")
		quit(0)
	else:
		print("SMOKE_DOUBAO_V2_FAIL")
		quit(1)

func _fmt(m: MangqiMove) -> String:
	if m == null:
		return "null"
	return "%d,%d->%d,%d flip=%s cap=%s" % [m.from_x, m.from_y, m.to_x, m.to_y, m.is_flip, m.is_capture]
