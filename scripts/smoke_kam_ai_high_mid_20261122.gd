## 冚棋學校高／中／低引擎拆分煙測（2026-11-22）。
extends SceneTree

var _fails: int = 0
var _passed: int = 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SMOKE_KAM_AI_HIGH_MID_20261122 start")
	_test_school_mapping()
	_test_labels_unchanged()
	_test_low_matches_baseline()
	_test_mate_in_one()
	_test_high_deeper_than_mid()
	_test_no_peek_dark_type()
	_test_sacrifice_gate()
	_test_engines_return_moves()
	if _fails == 0:
		print("SMOKE_KAM_AI_HIGH_MID_20261122_OK passed=", _passed)
		quit(0)
	else:
		print("SMOKE_KAM_AI_HIGH_MID_20261122_FAIL fails=", _fails, " passed=", _passed)
		quit(1)

func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS ", msg)
	else:
		_fails += 1
		print("  FAIL ", msg)

func _mlabel(mv: MangqiKamMove) -> String:
	if mv == null:
		return "null"
	return mv.label()

func _fresh() -> MangqiKamRules:
	var r := MangqiKamRules.new()
	r.board.clear()
	MangqiKamPiece.reset_id_counter()
	r.side_to_move = MangqiKamPiece.ColorSide.RED
	r.outcome = MangqiWinCondition.Outcome.NONE
	r.last_message = ""
	r.plies_played = 0
	r.no_capture_plies = 0
	r.consecutive_checks = 0
	r.last_check_side = -1
	r.chase_piece_id = -1
	r.chase_side = -1
	r.chase_count = 0
	r.private_loss_log = {
		MangqiKamPiece.ColorSide.RED: [],
		MangqiKamPiece.ColorSide.BLACK: [],
	}
	r.public_captures.clear()
	return r

func _put(r: MangqiKamRules, x: int, y: int, t: MangqiKamPiece.Type, side: int, revealed: bool) -> MangqiKamPiece:
	var p := MangqiKamPiece.new(t, side as MangqiKamPiece.ColorSide, revealed)
	p.start_x = x
	p.start_y = y
	r.board.set_piece(x, y, p)
	return p

func _ai(level: int, seed: int = 12345) -> MangqiKamAi:
	var a := MangqiKamAi.new()
	a.level = level
	a.rng.seed = seed
	return a

func _pick(level: int, rules: MangqiKamRules, seed: int = 12345) -> MangqiKamMove:
	return _ai(level, seed).choose_move(rules)

func _is(mv: MangqiKamMove, fx: int, fy: int, tx: int, ty: int) -> bool:
	return mv != null and mv.from_x == fx and mv.from_y == fy and mv.to_x == tx and mv.to_y == ty

func _test_school_mapping() -> void:
	print("-- school mapping")
	var home: Node = (load("res://scripts/ui/home_ui.gd") as Script).new()
	var kam_h: int = int(home._school_flow_kam_level(0))
	var kam_m: int = int(home._school_flow_kam_level(1))
	var kam_l: int = int(home._school_flow_kam_level(2))
	_assert(kam_h == int(MangqiKamSession.AiLevel.HARD), "學校冚棋高＝HARD")
	_assert(kam_m == int(MangqiKamSession.AiLevel.GEMINI), "學校冚棋中＝GEMINI")
	_assert(kam_l == int(MangqiKamSession.AiLevel.MID), "學校冚棋低＝MID")
	_assert(kam_h != kam_m and kam_m != kam_l and kam_h != kam_l, "學校冚棋高≠中≠低")
	_assert(int(home._school_flow_classic_level(0)) == int(MangqiMatchSession.AiLevel.CHAO_SAI), "經典高不變")
	_assert(int(home._school_flow_classic_level(1)) == int(MangqiMatchSession.AiLevel.DIFF5), "經典中不變")
	_assert(int(home._school_flow_classic_level(2)) == int(MangqiMatchSession.AiLevel.GEMINI), "經典低不變")
	_assert(int(home._school_flow_four_level(0)) == int(MangqiFourMatchSession.AiLevel.HARD), "四人高不變")
	_assert(int(home._school_flow_four_level(1)) == int(MangqiFourMatchSession.AiLevel.SAI), "四人中不變")
	_assert(int(home._school_flow_four_level(2)) == int(MangqiFourMatchSession.AiLevel.MID), "四人低不變")
	home.free()

func _test_labels_unchanged() -> void:
	print("-- overlay labels")
	_assert(MangqiKamSession.difficulty_label(MangqiKamSession.AiLevel.EASY) == "GPT", "EASY 仍 GPT")
	_assert(MangqiKamSession.difficulty_label(MangqiKamSession.AiLevel.MID) == "Grok", "MID 仍 Grok")
	_assert(MangqiKamSession.difficulty_label(MangqiKamSession.AiLevel.HARD) == "Sai", "HARD 仍 Sai")

func _test_low_matches_baseline() -> void:
	print("-- low vs frozen MID baseline")
	var seeds: Array = [1, 7, 42, 20261122]
	for s in seeds:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(s)
		var r1 := MangqiKamRules.new()
		r1.start_new(rng)
		var r2 := MangqiKamRules.new()
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = int(s)
		r2.start_new(rng2)
		var live := _ai(int(MangqiKamSession.AiLevel.MID), 999 + int(s))
		var base := MangqiKamAiMidBaseline.new()
		base.level = 1
		base.rng.seed = 999 + int(s)
		var m1: MangqiKamMove = live.choose_move(r1)
		var m2: MangqiKamMove = base.choose_move(r2)
		_assert(_same(m1, m2), "開局種子 %s 低＝改前 MID %s vs %s" % [s, _mlabel(m1), _mlabel(m2)])
	# Constructed capture position (same board, same seed).
	var a := _capture_choice_board()
	var b := _capture_choice_board()
	var live2 := _ai(int(MangqiKamSession.AiLevel.MID), 4242)
	var base2 := MangqiKamAiMidBaseline.new()
	base2.level = 1
	base2.rng.seed = 4242
	var c1: MangqiKamMove = live2.choose_move(a)
	var c2: MangqiKamMove = base2.choose_move(b)
	_assert(_same(c1, c2), "吃子局面低＝改前 MID %s vs %s" % [_mlabel(c1), _mlabel(c2)])

func _same(a: MangqiKamMove, b: MangqiKamMove) -> bool:
	if a == null and b == null:
		return true
	if a == null or b == null:
		return false
	return a.from_x == b.from_x and a.from_y == b.from_y and a.to_x == b.to_x and a.to_y == b.to_y

func _capture_choice_board() -> MangqiKamRules:
	var r := _fresh()
	_put(r, 5, 9, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 3, 0, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true)
	_put(r, 0, 9, MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 0, 4, MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.BLACK, true)
	_put(r, 2, 6, MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.RED, true)
	return r

func _mate_in_one_board() -> MangqiKamRules:
	# Red chariot (0,2)→(0,0) mates: back-rank + horse (6,2) + chariot (8,1).
	# Distraction chariot sits on file 7 so it cannot interpose on rank 0.
	var r := _fresh()
	_put(r, 5, 9, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 4, 0, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true)
	_put(r, 0, 2, MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 8, 1, MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 6, 2, MangqiKamPiece.Type.HORSE, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 7, 5, MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 7, 4, MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.BLACK, true)
	return r

func _test_mate_in_one() -> void:
	print("-- mate in 1")
	var rh := _mate_in_one_board()
	var rm := _mate_in_one_board()
	var legal: Array = rh.get_legal_moves()
	var has_mate_move := false
	for m0 in legal:
		var m: MangqiKamMove = m0
		if _is(m, 0, 2, 0, 0):
			has_mate_move = true
	_assert(has_mate_move, "將死1步著（0,2）→（0,0）合法")
	# Confirm it is actually mate.
	if has_mate_move:
		var ok := rh.try_apply(MangqiKamMove.new(0, 2, 0, 0))
		_assert(ok and rh.is_finished(), "（0,2）→（0,0）走完即終局：%s" % rh.last_message)
	var h: MangqiKamMove = _pick(int(MangqiKamSession.AiLevel.HARD), _mate_in_one_board(), 11)
	var g: MangqiKamMove = _pick(int(MangqiKamSession.AiLevel.GEMINI), rm, 11)
	_assert(_is(h, 0, 2, 0, 0), "高選將死1步 %s" % _mlabel(h))
	_assert(_is(g, 0, 2, 0, 0), "中選將死1步 %s" % _mlabel(g))

func _deeper_tactic_board() -> MangqiKamRules:
	# 紅馬 (1,5) 可吃無根卒 (2,3)，但一走就不再保護己車 (0,7)；
	# 黑馬 (2,8) 下一手吃掉這枚車。黑馬與紅車不同線，紅車吃不到它。
	# 禁送子閘只看落地的馬是否被吃，看不出這步會賣掉另一枚車。
	# 中＝1 層吃子分會選馬吃卒；高＝2–3 層會看到丟車而改走安全著（例如兵 (2,6)→(2,5)）。
	var r := _fresh()
	_put(r, 5, 9, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 3, 0, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true)
	_put(r, 0, 7, MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 1, 5, MangqiKamPiece.Type.HORSE, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 2, 6, MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 2, 8, MangqiKamPiece.Type.HORSE, MangqiKamPiece.ColorSide.BLACK, true)
	_put(r, 2, 3, MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.BLACK, true)
	return r

func _test_high_deeper_than_mid() -> void:
	print("-- high deeper than mid (2-ply hanging chariot)")
	var probe := _deeper_tactic_board()
	var has_cap := false
	var has_safe := false
	for m0 in probe.get_legal_moves():
		var m: MangqiKamMove = m0
		if _is(m, 1, 5, 2, 3):
			has_cap = true
		if _is(m, 2, 6, 2, 5):
			has_safe = true
	_assert(has_cap, "誘著馬吃卒（1,5）→（2,3）合法")
	_assert(has_safe, "安全進兵（2,6）→（2,5）合法")
	var h: MangqiKamMove = _pick(int(MangqiKamSession.AiLevel.HARD), _deeper_tactic_board(), 21)
	var g: MangqiKamMove = _pick(int(MangqiKamSession.AiLevel.GEMINI), _deeper_tactic_board(), 21)
	_assert(_is(g, 1, 5, 2, 3), "中只看1層，選馬吃卒 %s" % _mlabel(g))
	_assert(not _is(h, 1, 5, 2, 3), "高看到2層丟車，不選馬吃卒（選了 %s）" % _mlabel(h))
	_assert(h != null, "高仍回著")

func _opening_with_type(dark_type: MangqiKamPiece.Type) -> MangqiKamRules:
	var r := _fresh()
	_put(r, 4, 9, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 4, 0, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true)
	# Block flying general.
	_put(r, 4, 3, MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.BLACK, false)
	# Red dark pieces on standard squares; the (0,9) chariot-square type is the test variable.
	var slots: Array = MangqiKamBoard.standard_slots(MangqiKamPiece.ColorSide.RED)
	var bag: Array = [
		MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.Type.HORSE, MangqiKamPiece.Type.ELEPHANT,
		MangqiKamPiece.Type.ADVISOR, MangqiKamPiece.Type.ADVISOR, MangqiKamPiece.Type.ELEPHANT,
		MangqiKamPiece.Type.HORSE, MangqiKamPiece.Type.CANNON, MangqiKamPiece.Type.CANNON,
		MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.Type.SOLDIER,
		MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.Type.SOLDIER,
	]
	# Leave one slot (0,9) for the variable type; remaining 14 types from bag (drop one chariot or one soldier to keep counts near-legal, but hidden anyway).
	var i := 0
	for sl in slots:
		var x: int = int(sl["x"])
		var y: int = int(sl["y"])
		var t: MangqiKamPiece.Type
		if x == 0 and y == 9:
			t = dark_type
		else:
			t = bag[i] as MangqiKamPiece.Type
			i += 1
		_put(r, x, y, t, MangqiKamPiece.ColorSide.RED, false)
	for sl2 in MangqiKamBoard.standard_slots(MangqiKamPiece.ColorSide.BLACK):
		var bx: int = int(sl2["x"])
		var by: int = int(sl2["y"])
		if bx == 4 and by == 3:
			continue
		_put(r, bx, by, sl2["type"] as MangqiKamPiece.Type, MangqiKamPiece.ColorSide.BLACK, false)
	return r

func _test_no_peek_dark_type() -> void:
	print("-- no peek at dark piece.type")
	for level in [int(MangqiKamSession.AiLevel.HARD), int(MangqiKamSession.AiLevel.GEMINI)]:
		var a: MangqiKamMove = _pick(level, _opening_with_type(MangqiKamPiece.Type.CHARIOT), 77)
		var b: MangqiKamMove = _pick(level, _opening_with_type(MangqiKamPiece.Type.SOLDIER), 77)
		var tag := "高" if level == int(MangqiKamSession.AiLevel.HARD) else "中"
		_assert(_same(a, b), "%s 決策不因未揭真身而變 %s vs %s" % [tag, _mlabel(a), _mlabel(b)])
		# Also a mid-game dark victim: swapping its hidden type must not change the choice.
		var r1 := _dark_victim_board(MangqiKamPiece.Type.CHARIOT)
		var r2 := _dark_victim_board(MangqiKamPiece.Type.SOLDIER)
		var c1: MangqiKamMove = _pick(level, r1, 88)
		var c2: MangqiKamMove = _pick(level, r2, 88)
		_assert(_same(c1, c2), "%s 吃暗子不讀真身 %s vs %s" % [tag, _mlabel(c1), _mlabel(c2)])

func _dark_victim_board(hidden: MangqiKamPiece.Type) -> MangqiKamRules:
	var r := _fresh()
	_put(r, 5, 9, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 3, 0, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true)
	_put(r, 0, 9, MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true)
	# Dark black piece on a soldier square (0,3) — assumed soldier, true type varies.
	var d := _put(r, 0, 3, hidden, MangqiKamPiece.ColorSide.BLACK, false)
	d.start_x = 0
	d.start_y = 3
	_put(r, 2, 6, MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.RED, true)
	return r

func _test_sacrifice_gate() -> void:
	print("-- sacrifice gate")
	var r := _fresh()
	_put(r, 5, 9, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 3, 0, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true)
	_put(r, 0, 7, MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true)
	_put(r, 0, 0, MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.BLACK, true)
	_put(r, 2, 6, MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.RED, true)
	# (0,7)→(0,4) hangs the chariot to (0,0) if path 0,6..0,1 empty.
	for level in [int(MangqiKamSession.AiLevel.MID), int(MangqiKamSession.AiLevel.GEMINI), int(MangqiKamSession.AiLevel.HARD)]:
		var board := _fresh()
		_put(board, 5, 9, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true)
		_put(board, 3, 0, MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true)
		_put(board, 0, 7, MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true)
		_put(board, 0, 0, MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.BLACK, true)
		_put(board, 2, 6, MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.RED, true)
		var mv: MangqiKamMove = _pick(level, board, 3)
		var hung := mv != null and mv.from_x == 0 and mv.from_y == 7 and mv.to_x == 0 and mv.to_y == 4
		_assert(not hung, "level %s 禁送子閘擋車送吃 %s" % [level, _mlabel(mv)])
		_assert(mv != null, "level %s 仍能回著" % level)

func _test_engines_return_moves() -> void:
	print("-- engines return legal opening moves in time")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for level in [int(MangqiKamSession.AiLevel.MID), int(MangqiKamSession.AiLevel.GEMINI), int(MangqiKamSession.AiLevel.HARD)]:
		var r := MangqiKamRules.new()
		r.start_new(rng)
		var t0 := Time.get_ticks_msec()
		var mv: MangqiKamMove = _pick(level, r, 5)
		var dt := Time.get_ticks_msec() - t0
		var legal := r.is_legal(mv) if mv != null else false
		_assert(legal, "level %s 開局回合法著 %s (%d ms)" % [level, _mlabel(mv), dt])
		_assert(dt < 5000, "level %s 開局用時可接受 %d ms" % [level, dt])
