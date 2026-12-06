## Smoke 2026-11-22：禁送子硬閘（經典／四人／冚）＋立體踏子規則＋學校立體難度接線。
## 構造可重現局面，不靠開局洗牌。
extends SceneTree

var _failed: int = 0

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	_failed += 1
	push_error("FAIL " + msg)
	print("FAIL ", msg)

func _ok(msg: String) -> void:
	print("OK ", msg)

func _fmt(m: MangqiMove) -> String:
	if m == null:
		return "null"
	if m.is_flip:
		return "FLIP(%d,%d)" % [m.from_x, m.from_y]
	return "(%d,%d)->(%d,%d) cap=%s" % [m.from_x, m.from_y, m.to_x, m.to_y, m.is_capture]

func _is_walk_chariot_beside_enemy_chariot(board: MangqiBoard, move: MangqiMove, side: int) -> bool:
	if move == null or move.is_flip:
		return false
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover == null or not mover.is_revealed or mover.type != MangqiPiece.Type.CHARIOT or int(mover.color) != int(side):
		return false
	var dest: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	if dest != null:
		return false  # 吃子不是「走到旁邊」
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for d in 4:
		var ax: int = move.to_x + dx[d]
		var ay: int = move.to_y + dy[d]
		var p: MangqiPiece = board.get_piece(ax, ay)
		if p == null or not p.is_revealed or not p.is_on_board:
			continue
		if p.type == MangqiPiece.Type.CHARIOT and int(p.color) != int(side):
			return true
	return false

## 優勢方明車可走到對方明車旁，同時有翻子／安全移動。
func _fill_lead_chariot_trap(board: MangqiBoard) -> void:
	board.clear()
	MangqiPiece.reset_id_counter()
	# y=3：黑車旁空格是送子目標；紅將不與黑車相鄰，避免將直接吃車。
	board.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	board.set_piece(1, 3, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(2, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false))
	board.set_piece(3, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	# y=2
	board.set_piece(0, 2, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	# (1,2) empty: 紅車可走進，與黑車相鄰（送子）
	board.set_piece(2, 2, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	board.set_piece(3, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	# y=1
	board.set_piece(0, 1, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	# (2,1) empty: 紅車／馬的安全格
	board.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	# y=0
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	board.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	board.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))

func _prep_four(level: int) -> MangqiFourMatchSession:
	var session := MangqiFourMatchSession.new()
	session.set_four_cast([
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.LETIAN,
		MangqiCornerCast.Id.LONGGE,
	])
	session.start_match(level, MangqiFourMatchSession.Mode.PVAI)
	var rules: MangqiFourMatchRules = session.rules
	_fill_lead_chariot_trap(rules.board)
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.BLACK
	rules.opponent_color = MangqiPiece.ColorSide.RED
	rules.plies_played = 8
	rules.phase = MangqiFourMatchRules.Phase.OPP_LEFT
	return session

func _assert_no_chariot_sac(label: String, board: MangqiBoard, side: int, move: MangqiMove) -> void:
	if move == null:
		_fail("%s chose null" % label)
		return
	if _is_walk_chariot_beside_enemy_chariot(board, move, side):
		_fail("%s walked chariot beside enemy chariot: %s" % [label, _fmt(move)])
	else:
		_ok("%s avoided chariot sac → %s" % [label, _fmt(move)])

func _test_eval_helpers() -> void:
	var board := MangqiBoard.new()
	_fill_lead_chariot_trap(board)
	var side := MangqiPiece.ColorSide.RED
	var legal: Array = MangqiAiEval.legal_moves(board, side)
	var sac: MangqiMove = null
	var safe_n := 0
	for m in legal:
		if _is_walk_chariot_beside_enemy_chariot(board, m, side):
			sac = m
			if not MangqiAiEval.is_sacrifice_move(board, m, side):
				_fail("quiet chariot walk not classified as sacrifice")
		elif not MangqiAiEval.is_sacrifice_move(board, m, side):
			safe_n += 1
	if sac == null:
		_fail("constructed board missing chariot-beside-chariot move")
		return
	if safe_n <= 0:
		_fail("constructed board has no non-sacrifice legal move")
		return
	var kept: Array = MangqiAiEval.filter_sacrifice_moves(board, side, legal)
	for m in kept:
		if _is_walk_chariot_beside_enemy_chariot(board, m, side):
			_fail("filter kept chariot sacrifice while alternatives exist")
			return
	_ok("eval helpers: sac detected, filter dropped it (kept=%d safe=%d legal=%d)" % [kept.size(), safe_n, legal.size()])

func _test_four_no_sac() -> void:
	var cases: Array = [
		{"lv": MangqiFourMatchSession.AiLevel.HARD, "name": "四人高HARD", "mm": 0},
		{"lv": MangqiFourMatchSession.AiLevel.HARD, "name": "四人高HARD-scaled5", "mm": 10},
		{"lv": MangqiFourMatchSession.AiLevel.SAI, "name": "四人中SAI", "mm": 0},
		{"lv": MangqiFourMatchSession.AiLevel.MID, "name": "四人低MID", "mm": 0},
	]
	for c in cases:
		for seed in range(1, 9):
			var sess: MangqiFourMatchSession = _prep_four(int(c["lv"]))
			var ai: MangqiFourAi = sess._ai
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			ai._rng = rng
			if int(c["mm"]) > 0:
				ai.seat_moves = [0, int(c["mm"]), 0, 0]
			var mv: MangqiMove = ai.choose_move(sess.rules)
			_assert_no_chariot_sac("%s seed=%d path=%s" % [c["name"], seed, ai.last_chao_sai_path], sess.rules.board, MangqiPiece.ColorSide.RED, mv)

func _classic_engine(kind: String, seed: int):
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	match kind:
		"CHAO_SAI":
			var sai := MangqiSaiAi.new(rng)
			sai.handoff_enabled = true
			sai.handoff_target = "diff5"
			return sai
		"CHAO_SAI_HANDOFF":
			var sai2 := MangqiSaiAi.new(rng)
			sai2.handoff_enabled = true
			sai2.handoff_target = "diff5"
			sai2.moves_made = 20
			return sai2
		"DIFF5":
			return MangqiScaledAi.new(rng, 5)
		"GEMINI":
			return MangqiGeminiAi.new(rng)
		"MID":
			return MangqiMidAi.new(rng)
		"EASY":
			return MangqiEasyAi.new(rng)
		_:
			return null

func _test_classic_no_sac() -> void:
	var kinds := ["CHAO_SAI", "CHAO_SAI_HANDOFF", "DIFF5", "GEMINI", "MID", "EASY"]
	for kind in kinds:
		for seed in range(1, 7):
			var board := MangqiBoard.new()
			_fill_lead_chariot_trap(board)
			var eng = _classic_engine(kind, seed)
			var mv: MangqiMove = null
			if eng is MangqiGeminiAi or eng is MangqiSaiAi or eng is MangqiScaledAi:
				mv = eng.choose_move(board, MangqiPiece.ColorSide.RED, null)
			else:
				mv = eng.choose_move(board, MangqiPiece.ColorSide.RED)
			_assert_no_chariot_sac("經典%s seed=%d" % [kind, seed], board, MangqiPiece.ColorSide.RED, mv)

func _test_only_sac_allowed() -> void:
	var board := MangqiBoard.new()
	board.clear()
	MangqiPiece.reset_id_counter()
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	board.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(0, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	# (1,1) 空但被 (1,2) 黑將盯住，走去也是送子；將無法吃兵。
	board.set_piece(1, 2, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	var side := MangqiPiece.ColorSide.RED
	var legal: Array = MangqiAiEval.legal_moves(board, side)
	if legal.is_empty():
		_fail("only-sac board has no legal moves")
		return
	var all_sac := true
	var has_walk := false
	for m in legal:
		if not MangqiAiEval.is_sacrifice_move(board, m, side):
			all_sac = false
		if _is_walk_chariot_beside_enemy_chariot(board, m, side):
			has_walk = true
	if not all_sac:
		_fail("only-sac board still has a non-sacrifice move")
		return
	if not has_walk:
		_fail("only-sac board missing chariot walk")
		return
	var kept: Array = MangqiAiEval.filter_sacrifice_moves(board, side, legal)
	if kept.size() != legal.size():
		_fail("filter must keep all moves when only sacrifices remain")
		return
	var mid := MangqiMidAi.new()
	mid._rng.seed = 3
	var mv: MangqiMove = mid.choose_move(board, side)
	if mv == null:
		_fail("only-sac Mid chose null")
		return
	if not MangqiAiEval.is_sacrifice_move(board, mv, side):
		_fail("only-sac Mid did not play a sacrifice")
		return
	_ok("only-sac exception: Mid played %s" % _fmt(mv))

func _test_general_capture_and_even_trade() -> void:
	# 卒吃將（即使落地被車盯）不得當送子。
	var b1 := MangqiBoard.new()
	b1.clear()
	MangqiPiece.reset_id_counter()
	b1.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(1, 2, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b1.set_piece(1, 3, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b1.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	var cap_gen := MangqiMove.new(1, 1, 1, 2, false, true)
	if not MangqiAiEval.is_general_capture(b1, cap_gen):
		_fail("soldier-eats-general not detected")
	elif MangqiAiEval.is_sacrifice_move(b1, cap_gen, MangqiPiece.ColorSide.RED):
		_fail("eating enemy general wrongly marked sacrifice")
	else:
		_ok("general capture is not a sacrifice")
	var mid := MangqiMidAi.new()
	mid._rng.seed = 2
	var mv1: MangqiMove = mid.choose_move(b1, MangqiPiece.ColorSide.RED)
	if mv1 == null or not MangqiAiEval.is_general_capture(b1, mv1):
		_fail("Mid should take hanging soldier-eats-general, got %s" % _fmt(mv1))
	else:
		_ok("Mid took general capture %s" % _fmt(mv1))

	# 車先吃對等車（可被另一車反吃）不是送子。
	var b2 := MangqiBoard.new()
	b2.clear()
	MangqiPiece.reset_id_counter()
	b2.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b2.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b2.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b2.set_piece(1, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b2.set_piece(2, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b2.set_piece(4, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	var even := MangqiMove.new(1, 1, 1, 2, false, true)
	var net: int = MangqiAiEval.net_trade(b2, even, MangqiPiece.ColorSide.RED)
	if MangqiAiEval.is_sacrifice_move(b2, even, MangqiPiece.ColorSide.RED):
		_fail("even chariot exchange marked sacrifice net=%d" % net)
	else:
		_ok("even chariot exchange not a sacrifice net=%d" % net)
	var kept: Array = MangqiAiEval.filter_sacrifice_moves(b2, MangqiPiece.ColorSide.RED, MangqiAiEval.legal_moves(b2, MangqiPiece.ColorSide.RED))
	var kept_even := false
	for m in kept:
		if m != null and int(m.from_x) == 1 and int(m.from_y) == 1 and int(m.to_x) == 1 and int(m.to_y) == 2:
			kept_even = true
	if not kept_even:
		_fail("filter dropped even chariot exchange")
	else:
		_ok("filter kept even chariot exchange")

func _test_kam_no_sac() -> void:
	var rules := MangqiKamRules.new()
	rules.start_new()
	rules.board.clear()
	MangqiKamPiece.reset_id_counter()
	var rg := MangqiKamPiece.new(MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true)
	rg.start_x = 4
	rg.start_y = 9
	rules.board.set_piece(4, 9, rg)
	var bg := MangqiKamPiece.new(MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true)
	bg.start_x = 4
	bg.start_y = 0
	rules.board.set_piece(4, 0, bg)
	var rc := MangqiKamPiece.new(MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true)
	rules.board.set_piece(0, 7, rc)
	var bc := MangqiKamPiece.new(MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.BLACK, true)
	rules.board.set_piece(0, 4, bc)
	var rh := MangqiKamPiece.new(MangqiKamPiece.Type.HORSE, MangqiKamPiece.ColorSide.RED, true)
	rules.board.set_piece(7, 9, rh)
	var rs := MangqiKamPiece.new(MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.RED, true)
	rules.board.set_piece(2, 6, rs)
	rules.side_to_move = MangqiKamPiece.ColorSide.RED
	rules.plies_played = 4
	var legal: Array = rules.get_legal_moves()
	if legal.is_empty():
		_fail("冚棋 constructed position has no legal moves")
		return
	var ai := MangqiKamAi.new()
	for lv in [MangqiKamSession.AiLevel.HARD, MangqiKamSession.AiLevel.MID, MangqiKamSession.AiLevel.EASY]:
		ai.level = lv
		ai.rng.seed = 11
		var filtered: Array = ai._filter_sacrifice_moves(rules, legal)
		var has_safe := false
		for m in legal:
			if not ai._is_sacrifice_move(rules, m as MangqiKamMove):
				has_safe = true
				break
		var mv: MangqiKamMove = ai.choose_move(rules)
		if mv == null:
			_fail("冚棋 level=%d chose null" % lv)
			continue
		if has_safe and ai._is_sacrifice_move(rules, mv):
			_fail("冚棋 level=%d chose sacrifice %s while safe exists (filtered=%d legal=%d)" % [lv, mv.label(), filtered.size(), legal.size()])
		else:
			_ok("冚棋 level=%d chose %s" % [lv, mv.label()])

func _stack_base() -> MangqiStackRules:
	var r := MangqiStackRules.new()
	r.board.clear()
	MangqiPiece.reset_id_counter()
	r.color_assigned = true
	r.side_to_move = MangqiPiece.ColorSide.RED
	r.plies_played = 2
	r.outcome = MangqiWinCondition.Outcome.NONE
	return r

func _has_step(r: MangqiStackRules, fx: int, fy: int, tx: int, ty: int) -> bool:
	return r.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, fx, fy, tx, ty))

func _test_stack_landing() -> void:
	# 1) 同級高度：將不可踏對方兵
	var r1 := _stack_base()
	r1.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	var gen1 := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true)
	r1.board.push_top(0, 0, gen1)
	r1.board.push_top(1, 0, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, true))
	var sol1 := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true)
	r1.board.push_top(1, 0, sol1)
	if r1.board.height_at(0, 0) != 2 or r1.board.height_at(1, 0) != 2:
		_fail("same-layer landing setup height")
	if _has_step(r1, 0, 0, 1, 0):
		_fail("將同層不可踏對方兵，但 STEP 仍合法")
	else:
		_ok("將同層不可踏對方兵")

	# 2) 己方將可踏己方任何子（高度合法）
	var r2 := _stack_base()
	var gen2 := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true)
	r2.board.push_top(0, 0, gen2)
	var own_sol := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)
	r2.board.push_top(1, 0, own_sol)
	if not _has_step(r2, 0, 0, 1, 0):
		_fail("將應可踏己方兵")
	else:
		_ok("將可踏己方兵")
	var r2b := _stack_base()
	r2b.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	r2b.board.push_top(1, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	if not _has_step(r2b, 0, 0, 1, 0):
		_fail("車應可踏己方馬")
	else:
		_ok("車可踏己方馬")

	# 3) 對方車不能吃將 → 將仍可依其他規則踏上去
	var r3 := _stack_base()
	r3.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	r3.board.push_top(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	if not _has_step(r3, 0, 0, 1, 0):
		_fail("將應可踏不能吃將的對方車")
	else:
		_ok("將可踏對方車（車不能吃將）")
	# 對照：將仍不可踏兵
	if _has_step(r1, 0, 0, 1, 0):
		_fail("對照失敗：將踏兵仍合法")

	# 4) 低兩層以上亦不可讓將踏對方兵
	var r4 := _stack_base()
	r4.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	r4.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	r4.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	r4.board.push_top(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	if r4.board.height_at(0, 0) != 3 or r4.board.height_at(1, 0) != 1:
		_fail("low-2 landing setup height")
	elif _has_step(r4, 0, 0, 1, 0):
		_fail("將低兩層不可踏對方兵，但 STEP 仍合法")
	else:
		_ok("將低兩層不可踏對方兵")

func _fill_stack_diff_board(r: MangqiStackRules) -> void:
	r.board.clear()
	MangqiPiece.reset_id_counter()
	# 紅車可安全吃黑兵；另有暗頂可翻；紅有明顯子力。
	r.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	r.board.push_top(0, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, false))
	r.board.push_top(2, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(2, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(3, 0, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(3, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(3, 2, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(2, 2, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	r.color_assigned = true
	r.side_to_move = MangqiPiece.ColorSide.RED
	r.plies_played = 6
	r.outcome = MangqiWinCondition.Outcome.NONE

func _kind_name(k: int) -> String:
	match k:
		MangqiStackMove.Kind.FLIP: return "FLIP"
		MangqiStackMove.Kind.CAPTURE: return "CAPTURE"
		MangqiStackMove.Kind.VCAPTURE: return "VCAPTURE"
		MangqiStackMove.Kind.STEP: return "STEP"
		MangqiStackMove.Kind.DESCEND: return "DESCEND"
		_: return str(k)

func _test_stack_difficulty() -> void:
	# Session 接線
	var s_high := MangqiStackSession.new()
	s_high.start(MangqiStackSession.Mode.PVAI, MangqiStackSession.AiLevel.HIGH)
	var s_mid := MangqiStackSession.new()
	s_mid.start(MangqiStackSession.Mode.PVAI, MangqiStackSession.AiLevel.MID)
	var s_low := MangqiStackSession.new()
	s_low.start(MangqiStackSession.Mode.PVAI, MangqiStackSession.AiLevel.LOW)
	var s_hot := MangqiStackSession.new()
	s_hot.start(MangqiStackSession.Mode.HOTSEAT, MangqiStackSession.AiLevel.LOW)
	if s_high.ai.difficulty != MangqiStackAi.Difficulty.HIGH:
		_fail("PvAI 高未接到 stack_ai.HIGH")
	if s_mid.ai.difficulty != MangqiStackAi.Difficulty.MID:
		_fail("PvAI 中未接到 stack_ai.MID")
	if s_low.ai.difficulty != MangqiStackAi.Difficulty.LOW:
		_fail("PvAI 低未接到 stack_ai.LOW")
	if s_hot.ai.difficulty != MangqiStackAi.Difficulty.HIGH:
		_fail("雙人熱座應跳過難度、沿用高")
	else:
		_ok("立體 session 高／中／低接線；雙人跳過難度")

	# 學校流程：home_ui 應對立體 PvAI 傳 diff。
	var home_src := FileAccess.get_file_as_string("res://scripts/ui/home_ui.gd")
	if "Mode.PVAI" in home_src and "stack_diff" in home_src and ", diff)" in home_src:
		_ok("home_ui 學校立體 PvAI 傳 diff")
	else:
		_fail("home_ui 學校立體 PvAI 未傳 diff")

	var counts: Dictionary = {
		MangqiStackAi.Difficulty.HIGH: {"CAPTURE": 0, "FLIP": 0, "OTHER": 0},
		MangqiStackAi.Difficulty.MID: {"CAPTURE": 0, "FLIP": 0, "OTHER": 0},
		MangqiStackAi.Difficulty.LOW: {"CAPTURE": 0, "FLIP": 0, "OTHER": 0},
	}
	for diff in [MangqiStackAi.Difficulty.HIGH, MangqiStackAi.Difficulty.MID, MangqiStackAi.Difficulty.LOW]:
		for seed in range(1, 13):
			var r := _stack_base()
			_fill_stack_diff_board(r)
			var ai := MangqiStackAi.new()
			ai.difficulty = diff
			ai.rng.seed = seed
			var mv: MangqiStackMove = ai.choose_move(r)
			if mv == null:
				_fail("stack diff=%d seed=%d null" % [diff, seed])
				continue
			var key := "OTHER"
			if mv.kind == MangqiStackMove.Kind.CAPTURE or mv.kind == MangqiStackMove.Kind.VCAPTURE:
				key = "CAPTURE"
			elif mv.kind == MangqiStackMove.Kind.FLIP:
				key = "FLIP"
			counts[diff][key] = int(counts[diff][key]) + 1
	print("STACK_DIFF_COUNTS ", counts)
	# 高應幾乎都吃安全兵；中應明顯更常翻；低也應與高可分辨。
	if int(counts[MangqiStackAi.Difficulty.HIGH]["CAPTURE"]) < 10:
		_fail("立體高檔在安全吃兵局面吃子過少: %s" % counts[MangqiStackAi.Difficulty.HIGH])
	if int(counts[MangqiStackAi.Difficulty.MID]["FLIP"]) <= int(counts[MangqiStackAi.Difficulty.HIGH]["FLIP"]) \
			and int(counts[MangqiStackAi.Difficulty.MID]["CAPTURE"]) >= int(counts[MangqiStackAi.Difficulty.HIGH]["CAPTURE"]):
		_fail("立體中檔與高檔不可分辨: mid=%s high=%s" % [counts[MangqiStackAi.Difficulty.MID], counts[MangqiStackAi.Difficulty.HIGH]])
	else:
		_ok("立體中／高可分辨 mid=%s high=%s" % [counts[MangqiStackAi.Difficulty.MID], counts[MangqiStackAi.Difficulty.HIGH]])
	if counts[MangqiStackAi.Difficulty.LOW] == counts[MangqiStackAi.Difficulty.HIGH] \
			or counts[MangqiStackAi.Difficulty.LOW] == counts[MangqiStackAi.Difficulty.MID]:
		_fail("立體低檔與其他檔相同: %s" % counts)
	else:
		_ok("立體低檔可分辨 low=%s" % counts[MangqiStackAi.Difficulty.LOW])

	# 立體禁送子：車走到可被對方立刻吃且無補償時，若有翻／安全吃則不可走。
	var rs := _stack_base()
	rs.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	rs.board.push_top(2, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	# (1,0) empty descend/step landing next to enemy chariot? height 0 empty is DESCEND not onto enemy.
	# Place a low own/dark or empty between? 立體吃是鄰格。把紅車降至與黑車同高的空格旁邊。
	# 更直接：紅車 STEP/DESCEND 到 (1,0)，黑車在 (1,1) 可 CAPTURE。
	rs.board.clear()
	MangqiPiece.reset_id_counter()
	rs.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	rs.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)) # h=2
	rs.board.push_top(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	rs.board.push_top(3, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, false))
	rs.board.push_top(2, 2, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	rs.color_assigned = true
	rs.side_to_move = MangqiPiece.ColorSide.RED
	rs.plies_played = 4
	var ai_s := MangqiStackAi.new()
	ai_s.difficulty = MangqiStackAi.Difficulty.HIGH
	ai_s.rng.seed = 4
	var legal_s: Array = rs.get_legal_moves()
	var has_safe_s := false
	var sac_steps: Array = []
	for m in legal_s:
		var mv0 := m as MangqiStackMove
		if ai_s._is_sacrifice_move(rs, mv0):
			if mv0.kind == MangqiStackMove.Kind.STEP or mv0.kind == MangqiStackMove.Kind.DESCEND:
				sac_steps.append(mv0)
		else:
			has_safe_s = true
	var pick: MangqiStackMove = ai_s.choose_move(rs)
	if pick == null:
		_fail("stack no-sac choose null")
	elif has_safe_s and ai_s._is_sacrifice_move(rs, pick):
		_fail("立體高檔在有非送子著時仍走送子 %s" % pick.label())
	else:
		_ok("立體禁送子閘生效 chosen=%s safe_exists=%s sac_quiet=%d" % [pick.label(), has_safe_s, sac_steps.size()])

func _run() -> void:
	print("SMOKE_DIFFICULTY_NO_SAC_STACK_LANDING_20261122_BEGIN")
	_test_eval_helpers()
	_test_four_no_sac()
	_test_classic_no_sac()
	_test_only_sac_allowed()
	_test_general_capture_and_even_trade()
	_test_kam_no_sac()
	_test_stack_landing()
	_test_stack_difficulty()
	if _failed == 0:
		print("SMOKE_DIFFICULTY_NO_SAC_STACK_LANDING_20261122_OK")
		quit(0)
	else:
		print("SMOKE_DIFFICULTY_NO_SAC_STACK_LANDING_20261122_FAIL count=", _failed)
		quit(1)
