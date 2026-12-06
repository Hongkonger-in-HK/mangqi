## 新經典 Gemini（2026-11-14）烟測。不是舊 V3（將立車／depth=6）驗收。
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true
	ok = _test_wiring() and ok
	ok = await _test_school_and_menu() and ok
	ok = _test_hidden_info() and ok
	ok = _test_chase_third() and ok
	ok = _test_legal_rules() and ok
	ok = _test_timing() and ok
	if ok:
		print("SMOKE_GEMINI_20261114_OK")
		quit(0)
	else:
		print("SMOKE_GEMINI_20261114_FAIL")
		quit(1)


func _test_wiring() -> bool:
	var ok := true
	var sess := MangqiMatchSession.new()
	sess.start_match(MangqiMatchSession.AiLevel.GEMINI, MangqiMatchSession.Mode.PVAI)
	var ai = sess.get("_ai")
	if not (ai is MangqiGeminiAi):
		push_error("FAIL start_match(GEMINI) is not MangqiGeminiAi, got %s" % str(ai))
		ok = false
	if ai is MangqiMidAi:
		push_error("FAIL start_match(GEMINI) still mapped to MangqiMidAi")
		ok = false
	if ai == null:
		return false
	var consts: Dictionary = ai.get_script().get_script_constant_map()
	if int(consts.get("ENGINE_GENERATION", 0)) != 20261114:
		push_error("FAIL ENGINE_GENERATION want 20261114 got %s" % str(consts.get("ENGINE_GENERATION", 0)))
		ok = false
	if consts.has("CHARIOT_NO_ENEMY_CHARIOT_BONUS"):
		push_error("FAIL V3 CHARIOT_NO_ENEMY_CHARIOT_BONUS still present")
		ok = false
	if consts.has("ASYM_TRADE_GENERAL_PENALTY"):
		push_error("FAIL V3 ASYM_TRADE_GENERAL_PENALTY still present")
		ok = false
	if int(consts.get("DEFAULT_DEPTH", 0)) == 6:
		push_error("FAIL DEFAULT_DEPTH==6 locked (old V3)")
		ok = false
	if int(consts.get("ENDGAME_DARK_THRESHOLD", -1)) != 6:
		push_error("FAIL ENDGAME_DARK_THRESHOLD want 6")
		ok = false
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.GEMINI) != "Gemini":
		push_error("FAIL GEMINI label")
		ok = false
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.DIFF5) != "難5":
		push_error("FAIL DIFF5 label changed")
		ok = false
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.CHAO_SAI) != "超 Sai":
		push_error("FAIL CHAO_SAI label changed")
		ok = false
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.MID) != "Grok":
		push_error("FAIL MID label changed")
		ok = false
	# 超 Sai／難 5／Grok 接線未改
	var s_chao := MangqiMatchSession.new()
	s_chao.start_match(MangqiMatchSession.AiLevel.CHAO_SAI)
	var a_chao = s_chao.get("_ai")
	if not (a_chao is MangqiSaiAi) or not bool(a_chao.handoff_enabled):
		push_error("FAIL CHAO_SAI wiring changed")
		ok = false
	var s5 := MangqiMatchSession.new()
	s5.start_match(MangqiMatchSession.AiLevel.DIFF5)
	if not (s5.get("_ai") is MangqiScaledAi):
		push_error("FAIL DIFF5 wiring changed")
		ok = false
	var s_m := MangqiMatchSession.new()
	s_m.start_match(MangqiMatchSession.AiLevel.MID)
	if not (s_m.get("_ai") is MangqiMidAi):
		push_error("FAIL MID/Grok wiring changed")
		ok = false
	if ok:
		print("WIRING_OK start_match(GEMINI)=MangqiGeminiAi gen=20261114 not MidAi not V3")
	return ok


func _test_school_and_menu() -> bool:
	var ok := true
	var h: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = h.new()
	get_root().add_child(home)
	await process_frame
	await process_frame
	home.accounts.current_player = {"username": "T", "rating": 1200}
	# 學校經典對檔
	if home._school_flow_classic_level(0) != MangqiMatchSession.AiLevel.CHAO_SAI:
		push_error("FAIL school classic high != CHAO_SAI")
		ok = false
	if home._school_flow_classic_level(1) != MangqiMatchSession.AiLevel.DIFF5:
		push_error("FAIL school classic mid != DIFF5")
		ok = false
	if home._school_flow_classic_level(2) != MangqiMatchSession.AiLevel.GEMINI:
		push_error("FAIL school classic low != GEMINI (still Grok/MID?)")
		ok = false
	# 四人／冚「低」仍是 MID
	if home._school_flow_four_level(2) != MangqiFourMatchSession.AiLevel.MID:
		push_error("FAIL school four low changed from MID")
		ok = false
	if home._school_flow_kam_level(2) != MangqiKamSession.AiLevel.MID:
		push_error("FAIL school kam low changed from MID")
		ok = false
	if home._school_flow_four_level(0) != MangqiFourMatchSession.AiLevel.HARD:
		push_error("FAIL school four high changed")
		ok = false
	if home._school_flow_kam_level(0) != MangqiKamSession.AiLevel.HARD:
		push_error("FAIL school kam high changed")
		ok = false
	# 主選單仍只有三檔，沒有 Gemini
	home._refresh_setup_diff_options()
	var classic: Array = []
	var ids: Array = []
	for i in home._setup_diff.item_count:
		classic.append(home._setup_diff.get_item_text(i))
		ids.append(home._setup_diff.get_item_id(i))
	var want := ["超 Sai", "難5", "Grok"]
	var want_ids := [
		int(MangqiMatchSession.AiLevel.CHAO_SAI),
		int(MangqiMatchSession.AiLevel.DIFF5),
		int(MangqiMatchSession.AiLevel.MID),
	]
	if classic != want:
		push_error("FAIL classic menu %s want %s" % [str(classic), str(want)])
		ok = false
	if ids != want_ids:
		push_error("FAIL classic menu ids %s" % str(ids))
		ok = false
	if "Gemini" in classic:
		push_error("FAIL Gemini mounted on classic main menu")
		ok = false
	if ok:
		print("SCHOOL_MENU_OK classic high/mid/low=CHAO_SAI/DIFF5/GEMINI menu=", classic, " four/kam low=MID")
	home.queue_free()
	return ok


func _make_dark(typ: MangqiPiece.Type, col: MangqiPiece.ColorSide) -> MangqiPiece:
	return MangqiPiece.new(typ, col, false)


func _make_open(typ: MangqiPiece.Type, col: MangqiPiece.ColorSide) -> MangqiPiece:
	return MangqiPiece.new(typ, col, true)


func _place_midgame_hidden(board: MangqiBoard, t_a: MangqiPiece.Type, t_b: MangqiPiece.Type) -> void:
	# 8 明 + 10 暗（>6）。兩格暗子真身 t_a／t_b 放在 (0,0) 與 (7,3)。
	board.clear()
	MangqiPiece.reset_id_counter()
	# 紅明
	board.set_piece(2, 1, _make_open(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED))
	board.set_piece(1, 1, _make_open(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED))
	board.set_piece(2, 2, _make_open(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED))
	board.set_piece(0, 2, _make_open(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED))
	# 黑明
	board.set_piece(5, 1, _make_open(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK))
	board.set_piece(6, 1, _make_open(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK))
	board.set_piece(5, 2, _make_open(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK))
	board.set_piece(7, 2, _make_open(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK))
	# 暗：10 枚。測試格 (0,0) (7,3)
	board.set_piece(0, 0, _make_dark(t_a, MangqiPiece.ColorSide.RED))
	board.set_piece(7, 3, _make_dark(t_b, MangqiPiece.ColorSide.BLACK))
	board.set_piece(1, 0, _make_dark(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED))
	board.set_piece(2, 0, _make_dark(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED))
	board.set_piece(3, 0, _make_dark(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED))
	board.set_piece(4, 0, _make_dark(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK))
	board.set_piece(5, 0, _make_dark(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK))
	board.set_piece(6, 0, _make_dark(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK))
	board.set_piece(3, 3, _make_dark(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED))
	board.set_piece(4, 3, _make_dark(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK))


func _fmt(m: MangqiMove) -> String:
	if m == null:
		return "null"
	return "%d,%d->%d,%d flip=%s cap=%s" % [m.from_x, m.from_y, m.to_x, m.to_y, m.is_flip, m.is_capture]


func _test_hidden_info() -> bool:
	var ok := true
	# >6：兩盤只差兩格暗子真身，決策應相同，且不得讀真身。
	var b1 := MangqiBoard.new()
	_place_midgame_hidden(b1, MangqiPiece.Type.CHARIOT, MangqiPiece.Type.SOLDIER)
	var b2 := MangqiBoard.new()
	_place_midgame_hidden(b2, MangqiPiece.Type.SOLDIER, MangqiPiece.Type.CHARIOT)
	if MangqiAiEval.count_dark(b1) <= 6 or MangqiAiEval.count_dark(b2) <= 6:
		push_error("FAIL hidden test board dark<=6")
		ok = false
	var rng1 := RandomNumberGenerator.new()
	rng1.seed = 20261114
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 20261114
	var ai1 := MangqiGeminiAi.new(rng1)
	var ai2 := MangqiGeminiAi.new(rng2)
	# 縮短預算以免烟測過久；資訊模型與預算無關。
	ai1.set("_budget_ms_override_unused", 0)
	var m1: MangqiMove = ai1.choose_move(b1, MangqiPiece.ColorSide.RED, null)
	var m2: MangqiMove = ai2.choose_move(b2, MangqiPiece.ColorSide.RED, null)
	if ai1.last_perfect_info or ai2.last_perfect_info:
		push_error("FAIL dark>6 used perfect info")
		ok = false
	if ai1.debug_read_hidden_type or ai2.debug_read_hidden_type:
		push_error("FAIL dark>6 peeked hidden type (debug_read_hidden_type)")
		ok = false
	if _fmt(m1) != _fmt(m2):
		push_error("FAIL dark>6 decision depends on hidden type %s vs %s" % [_fmt(m1), _fmt(m2)])
		ok = false
	# ≤6：允許讀真身
	var b3 := MangqiBoard.new()
	b3.clear()
	MangqiPiece.reset_id_counter()
	b3.set_piece(2, 1, _make_open(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED))
	b3.set_piece(5, 1, _make_open(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK))
	b3.set_piece(0, 0, _make_dark(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED))
	b3.set_piece(1, 0, _make_dark(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED))
	b3.set_piece(2, 0, _make_dark(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK))
	b3.set_piece(3, 0, _make_dark(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK))
	b3.set_piece(7, 3, _make_dark(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED))
	b3.set_piece(6, 3, _make_dark(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK))
	if MangqiAiEval.count_dark(b3) != 6:
		push_error("FAIL endgame board dark=%d want 6" % MangqiAiEval.count_dark(b3))
		ok = false
	var rng3 := RandomNumberGenerator.new()
	rng3.seed = 7
	var ai3 := MangqiGeminiAi.new(rng3)
	var m3: MangqiMove = ai3.choose_move(b3, MangqiPiece.ColorSide.RED, null)
	if not ai3.last_perfect_info:
		push_error("FAIL dark<=6 last_perfect_info=false")
		ok = false
	if not ai3.debug_read_hidden_type:
		push_error("FAIL dark<=6 did not read hidden type (allowed, expected for eval)")
		ok = false
	if m3 == null:
		push_error("FAIL dark<=6 returned null move")
		ok = false
	if ok:
		print("INFO_MODEL_OK dark>6 same=%s peeked=false; dark<=6 perfect=true peeked=true move=%s" % [_fmt(m1), _fmt(m3)])
	return ok


func _test_chase_third() -> bool:
	var ok := true
	var board := MangqiBoard.new()
	board.clear()
	MangqiPiece.reset_id_counter()
	var chaser := _make_open(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED)
	var target := _make_open(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK)
	var alt := _make_open(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED)
	var idle := _make_open(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK)
	board.set_piece(2, 1, chaser)
	board.set_piece(4, 1, target)
	board.set_piece(0, 0, alt)
	board.set_piece(7, 3, idle)
	var chase := MangqiChaseDelay.new()
	chase.warning_count = 2
	chase.current_pursuit_target_id = target.id
	chase.current_pursuit_chaser_id = chaser.id
	chase.current_pursuit_side = int(MangqiPiece.ColorSide.RED)
	chase.pursuit_streak = 14
	# (2,1)->(3,1) 安靜貼上目標，會是第 15 步第三警。
	var suicide := MangqiMove.new(2, 1, 3, 1, false, false)
	var preview: Dictionary = chase.preview_observe(board, suicide, int(MangqiPiece.ColorSide.RED))
	if not bool(preview.get("would_lose", false)):
		push_error("FAIL chase fixture would_lose=false (streak/geometry)")
		ok = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var ai := MangqiGeminiAi.new(rng)
	var mv: MangqiMove = ai.choose_move(board, MangqiPiece.ColorSide.RED, chase)
	if mv == null:
		push_error("FAIL chase third: null move")
		ok = false
	elif mv.from_x == 2 and mv.from_y == 1 and mv.to_x == 3 and mv.to_y == 1 and not mv.is_flip and not mv.is_capture:
		push_error("FAIL chose third-warning quiet chase %s" % _fmt(mv))
		ok = false
	if ok:
		print("CHASE_THIRD_OK avoided=%s would_lose_move=2,1->3,1 chose=%s" % [ok, _fmt(mv)])
	return ok


func _assert_move_legal_classic(board: MangqiBoard, m: MangqiMove, side: MangqiPiece.ColorSide) -> String:
	if m == null:
		return "null"
	var v := MangqiMoveValidator.new()
	if not v.is_legal(board, m, side):
		return "not-legal " + _fmt(m)
	if m.is_flip:
		return ""
	# 炮不跳吃、不吃暗子、將不吃卒（再保險核一次）
	if not MangqiBoard.are_adjacent(m.from_x, m.from_y, m.to_x, m.to_y):
		return "non-adjacent (cannon jump?) " + _fmt(m)
	var tgt: MangqiPiece = board.get_piece(m.to_x, m.to_y)
	if tgt != null and not tgt.is_revealed:
		return "captured-dark " + _fmt(m)
	var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
	if (
		mover != null
		and tgt != null
		and mover.type == MangqiPiece.Type.GENERAL
		and tgt.type == MangqiPiece.Type.SOLDIER
		and m.is_capture
	):
		return "general-eats-soldier " + _fmt(m)
	return ""


func _test_legal_rules() -> bool:
	var ok := true
	var v := MangqiMoveValidator.new()
	# 盤面含：炮、暗子、將與卒相鄰（將不可吃卒），以及可走／可翻。
	var board := MangqiBoard.new()
	board.clear()
	MangqiPiece.reset_id_counter()
	board.set_piece(1, 1, _make_open(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED))
	board.set_piece(3, 1, _make_dark(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK))  # 隔一格，若跳吃會非法
	board.set_piece(4, 1, _make_open(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK))
	board.set_piece(2, 2, _make_open(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED))
	board.set_piece(2, 3, _make_open(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK))  # 將不可吃
	board.set_piece(6, 2, _make_open(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK))
	board.set_piece(0, 0, _make_open(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED))
	board.set_piece(7, 0, _make_dark(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED))
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var ai := MangqiGeminiAi.new(rng)
	var mv: MangqiMove = ai.choose_move(board, MangqiPiece.ColorSide.RED, null)
	var err: String = _assert_move_legal_classic(board, mv, MangqiPiece.ColorSide.RED)
	if err != "":
		push_error("FAIL illegal chosen move %s" % err)
		ok = false
	# 再抽幾個開局／中局
	for seed in [1, 2, 3]:
		var b2 := MangqiBoard.new()
		var r := RandomNumberGenerator.new()
		r.seed = seed * 17
		b2.setup_initial(r)
		# 先翻兩枚讓雙方有明子
		var first: MangqiPiece = b2.get_piece(0, 0)
		if first != null:
			first.is_revealed = true
			var side0: MangqiPiece.ColorSide = first.color
			var opp: MangqiPiece.ColorSide = (
				MangqiPiece.ColorSide.BLACK if side0 == MangqiPiece.ColorSide.RED else MangqiPiece.ColorSide.RED
			)
			# 找一枚對方暗子翻開，避免無明子可走
			var found := false
			for x in MangqiBoard.WIDTH:
				for y in MangqiBoard.HEIGHT:
					var p: MangqiPiece = b2.get_piece(x, y)
					if p != null and not p.is_revealed and p.color == opp:
						p.is_revealed = true
						found = true
						break
				if found:
					break
			var r2 := RandomNumberGenerator.new()
			r2.seed = seed * 31
			var ai2 := MangqiGeminiAi.new(r2)
			var mv2: MangqiMove = ai2.choose_move(b2, side0, null)
			var e2: String = _assert_move_legal_classic(b2, mv2, side0)
			if e2 != "":
				push_error("FAIL opening sample seed=%s %s" % [str(seed), e2])
				ok = false
	if ok:
		print("LEGAL_OK chosen=%s no jump/dark/general-soldier" % _fmt(mv))
	return ok


func _test_timing() -> bool:
	var ok := true
	var times: Array = []
	for seed in [5, 8]:
		var board := MangqiBoard.new()
		var r := RandomNumberGenerator.new()
		r.seed = seed * 101
		board.setup_initial(r)
		# 翻開數枚，讓明子主搜與翻棋都有活
		var flipped := 0
		for x in MangqiBoard.WIDTH:
			for y in MangqiBoard.HEIGHT:
				var p: MangqiPiece = board.get_piece(x, y)
				if p != null and not p.is_revealed and flipped < 8:
					p.is_revealed = true
					flipped += 1
		var side: MangqiPiece.ColorSide = MangqiPiece.ColorSide.RED
		var r2 := RandomNumberGenerator.new()
		r2.seed = seed
		var ai := MangqiGeminiAi.new(r2)
		var t0: int = Time.get_ticks_msec()
		var mv: MangqiMove = ai.choose_move(board, side, null)
		var dt: int = Time.get_ticks_msec() - t0
		times.append(dt)
		if mv == null:
			push_error("FAIL timing null move")
			ok = false
		if dt > 1500:
			push_error("FAIL move took %d ms (>1.5s)" % dt)
			ok = false
		print("TIMING sample seed=%s ms=%s reported=%s depth=%s flipK=%s move=%s" % [
			str(seed), str(dt), str(ai.last_search_ms), str(ai.last_completed_depth), str(ai.last_flip_searched), _fmt(mv)
		])
	if ok:
		print("TIMING_OK times_ms=", times)
	return ok
