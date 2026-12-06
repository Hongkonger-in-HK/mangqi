## 新長捉：同子連追 5→1/3、10→2/3、15→3/3；三次落敗；翻棋／換子重置；退回舊格不即警。
extends SceneTree

func _init() -> void:
	var ok := true
	if MangqiChaseDelay.CHASE_WARNINGS_PAUSED:
		push_error("FAIL: CHASE_WARNINGS_PAUSED should be false")
		ok = false
	if MangqiChaseDelay.PURSUIT_STEPS_BEFORE_WARNING != 5 or MangqiChaseDelay.MAX_WARNINGS != 3:
		push_error("FAIL: constants")
		ok = false
	ok = _test_five_steps_warn_1() and ok
	ok = _test_ten_steps_warn_2() and ok
	ok = _test_three_warnings_loss() and ok
	ok = _test_cycle_no_instant_warn() and ok
	ok = _test_flip_resets_streak() and ok
	ok = _test_switch_chaser_resets() and ok
	ok = _test_warning_label() and ok
	if ok:
		print("CHASE_STEPS_OK")
		print("CHASE_NEW_RULES_OK")
	else:
		print("CHASE_STEPS_FAIL")
	quit(0 if ok else 1)

func _fresh_pair() -> Dictionary:
	MangqiPiece.reset_id_counter()
	var board := MangqiBoard.new()
	board.clear()
	var red := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var black := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true)
	board.set_piece(0, 0, red)
	board.set_piece(1, 0, black)
	return {"board": board, "chase": MangqiChaseDelay.new(), "red": red, "black": black}

func _move(board: MangqiBoard, fx: int, fy: int, tx: int, ty: int) -> void:
	board.apply_move(MangqiMove.new(fx, fy, tx, ty, false, false))

## 黑將沿軌道逃、紅車貼追；回傳每次 observe 的 warned。
func _run_chase_steps(chase: MangqiChaseDelay, board: MangqiBoard, steps: int) -> Array:
	var black_hops := [
		[1, 0, 2, 0], [2, 0, 3, 0], [3, 0, 4, 0], [4, 0, 5, 0], [5, 0, 6, 0], [6, 0, 7, 0],
		[7, 0, 7, 1], [7, 1, 6, 1], [6, 1, 5, 1], [5, 1, 4, 1],
		[4, 1, 3, 1], [3, 1, 2, 1], [2, 1, 1, 1], [1, 1, 0, 1], [0, 1, 0, 2], [0, 2, 1, 2],
		[1, 2, 2, 2], [2, 2, 3, 2], [3, 2, 4, 2], [4, 2, 5, 2],
		[5, 2, 6, 2], [6, 2, 7, 2], [7, 2, 7, 3], [7, 3, 6, 3], [6, 3, 5, 3], [5, 3, 4, 3],
		[4, 3, 3, 3], [3, 3, 2, 3], [2, 3, 1, 3], [1, 3, 0, 3],
	]
	var red_steps := [
		[0, 0, 1, 0], [1, 0, 2, 0], [2, 0, 3, 0], [3, 0, 4, 0], [4, 0, 5, 0], [5, 0, 6, 0],
		[6, 0, 7, 0], [7, 0, 7, 1], [7, 1, 6, 1], [6, 1, 5, 1],
		[5, 1, 4, 1], [4, 1, 3, 1], [3, 1, 2, 1], [2, 1, 1, 1], [1, 1, 0, 1], [0, 1, 0, 2],
		[0, 2, 1, 2], [1, 2, 2, 2], [2, 2, 3, 2], [3, 2, 4, 2],
		[4, 2, 5, 2], [5, 2, 6, 2], [6, 2, 7, 2], [7, 2, 7, 3], [7, 3, 6, 3], [6, 3, 5, 3],
		[5, 3, 4, 3], [4, 3, 3, 3], [3, 3, 2, 3], [2, 3, 1, 3],
	]
	var warned_flags: Array = []
	for i in steps:
		var bh: Array = black_hops[i]
		_move(board, bh[0], bh[1], bh[2], bh[3])
		var rs: Array = red_steps[i]
		var move := MangqiMove.new(rs[0], rs[1], rs[2], rs[3], false, false)
		var warned: bool = chase.observe_before_move(board, move, MangqiPiece.ColorSide.RED)
		warned_flags.append(warned)
		_move(board, rs[0], rs[1], rs[2], rs[3])
	return warned_flags

func _test_five_steps_warn_1() -> bool:
	var ctx := _fresh_pair()
	var flags: Array = _run_chase_steps(ctx["chase"], ctx["board"], 5)
	var chase: MangqiChaseDelay = ctx["chase"]
	for i in 4:
		if flags[i]:
			push_error("FAIL: step %d should not warn" % (i + 1))
			return false
	if not flags[4]:
		push_error("FAIL: step 5 should warn")
		return false
	if chase.warning_count != 1 or chase.pursuit_streak != 5:
		push_error("FAIL: after 5 expect warn=1 streak=5 got w=%d s=%d" % [chase.warning_count, chase.pursuit_streak])
		return false
	print("FIVE_STEPS_WARN_1_3_OK")
	return true

func _test_ten_steps_warn_2() -> bool:
	var ctx := _fresh_pair()
	var flags: Array = _run_chase_steps(ctx["chase"], ctx["board"], 10)
	var chase: MangqiChaseDelay = ctx["chase"]
	if not flags[4] or not flags[9]:
		push_error("FAIL: expect warn at 5 and 10 got %s" % str(flags))
		return false
	var mid_warns := 0
	for i in range(5, 9):
		if flags[i]:
			mid_warns += 1
	if mid_warns != 0:
		push_error("FAIL: no warn between 6-9")
		return false
	if chase.warning_count != 2 or chase.pursuit_streak != 10:
		push_error("FAIL: after 10 expect warn=2 streak=10 got w=%d s=%d" % [chase.warning_count, chase.pursuit_streak])
		return false
	print("TEN_STEPS_WARN_2_3_OK")
	return true

func _test_three_warnings_loss() -> bool:
	# 同一段連追到 15 → 第三警；經 MatchRules 判負
	var ctx := _fresh_pair()
	var flags: Array = _run_chase_steps(ctx["chase"], ctx["board"], 15)
	var chase: MangqiChaseDelay = ctx["chase"]
	if not (flags[4] and flags[9] and flags[14]):
		push_error("FAIL: expect warns at 5/10/15")
		return false
	if chase.warning_count != 3 or not chase.is_lost_by_chase_delay():
		push_error("FAIL: expect lost by chase count=%d" % chase.warning_count)
		return false
	# Via rules settle
	var rules := MangqiMatchRules.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	rules.start_new_match(rng)
	rules.colors_assigned = true
	rules.first_mover_color = MangqiPiece.ColorSide.RED
	rules.side_to_move = MangqiPiece.ColorSide.RED
	rules.warn_chase_delay(MangqiPiece.ColorSide.RED)
	rules.warn_chase_delay(MangqiPiece.ColorSide.RED)
	rules.warn_chase_delay(MangqiPiece.ColorSide.RED)
	if rules.chase_delay.warning_count != 3:
		push_error("FAIL: manual 3 warns count=%d" % rules.chase_delay.warning_count)
		return false
	if rules.get_outcome() != MangqiWinCondition.Outcome.BLACK_WIN:
		push_error("FAIL: red chase loss should be BLACK_WIN got %d" % rules.get_outcome())
		return false
	if not rules.lost_by_chase:
		push_error("FAIL: lost_by_chase flag")
		return false
	print("THREE_WARNINGS_LOSS_OK")
	return true

func _test_cycle_no_instant_warn() -> bool:
	MangqiPiece.reset_id_counter()
	var board := MangqiBoard.new()
	board.clear()
	var red := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var black := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true)
	# 黑 (2,1)；紅在其旁兩格 (2,0)↔(1,1) 來回 — 舊規則踩舊格即警，新規則只累 streak
	board.set_piece(2, 0, red)
	board.set_piece(2, 1, black)
	var chase := MangqiChaseDelay.new()
	var first := MangqiMove.new(2, 0, 1, 1, false, false)
	if chase.observe_before_move(board, first, MangqiPiece.ColorSide.RED):
		push_error("FAIL: first step should not warn")
		return false
	board.apply_move(first)
	var back := MangqiMove.new(1, 1, 2, 0, false, false)
	var warned: bool = chase.observe_before_move(board, back, MangqiPiece.ColorSide.RED)
	if warned or chase.warning_count != 0:
		push_error("FAIL: return to old square must NOT instant-warn got warned=%s count=%d" % [warned, chase.warning_count])
		return false
	if chase.pursuit_streak != 2:
		push_error("FAIL: streak should be 2 got %d" % chase.pursuit_streak)
		return false
	print("CYCLE_NO_INSTANT_WARN_OK")
	return true

func _test_flip_resets_streak() -> bool:
	var ctx := _fresh_pair()
	_run_chase_steps(ctx["chase"], ctx["board"], 5)
	var chase: MangqiChaseDelay = ctx["chase"]
	if chase.pursuit_streak != 5:
		push_error("FAIL: setup streak 5 got %d" % chase.pursuit_streak)
		return false
	var flip := MangqiMove.new(4, 4, 4, 4, true, false)
	chase.observe_before_move(ctx["board"], flip, MangqiPiece.ColorSide.RED)
	if chase.pursuit_streak != 0 or chase.current_pursuit_target_id != -1:
		push_error("FAIL: flip should clear streak")
		return false
	print("FLIP_RESETS_STREAK_OK")
	return true

func _test_switch_chaser_resets() -> bool:
	MangqiPiece.reset_id_counter()
	var board := MangqiBoard.new()
	board.clear()
	var red1 := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var red2 := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true)
	var black := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true)
	board.set_piece(0, 0, red1)
	board.set_piece(0, 2, red2)
	board.set_piece(1, 0, black)
	var chase := MangqiChaseDelay.new()
	# red1 追兩步（黑先逃）
	_move(board, 1, 0, 2, 0)
	var m1 := MangqiMove.new(0, 0, 1, 0, false, false)
	chase.observe_before_move(board, m1, MangqiPiece.ColorSide.RED)
	_move(board, 0, 0, 1, 0)
	_move(board, 2, 0, 2, 1)
	var m2 := MangqiMove.new(1, 0, 2, 0, false, false)
	chase.observe_before_move(board, m2, MangqiPiece.ColorSide.RED)
	_move(board, 1, 0, 2, 0)
	if chase.pursuit_streak != 2 or chase.current_pursuit_chaser_id != red1.id:
		push_error("FAIL: setup chaser streak got s=%d id=%d" % [chase.pursuit_streak, chase.current_pursuit_chaser_id])
		return false
	# 改走 red2 去貼黑（黑在 2,1；red2 在 0,2 → 移到 1,1 或 2,2）
	_move(board, 2, 1, 3, 1)
	var m3 := MangqiMove.new(0, 2, 1, 1, false, false)  # not adjacent to black at 3,1
	# 讓 red2 走到 (3,2) 貼 (3,1)
	board.apply_move(MangqiMove.new(0, 2, 3, 2, false, false))
	var m4 := MangqiMove.new(3, 2, 3, 0, false, false)  # end at (3,0) adj to (3,1)? yes orthogonal
	# Wait black is at 3,1; from 3,2 to 3,0 jumps over? apply is free in observe test.
	# Simpler: place red2 at (3,2), move to (4,1) — not adj. Move (3,2)→(3,1) would capture.
	# Move (3,2)→(2,1) adjacent to black(3,1).
	var switch_move := MangqiMove.new(3, 2, 2, 1, false, false)
	var warned: bool = chase.observe_before_move(board, switch_move, MangqiPiece.ColorSide.RED)
	if warned:
		push_error("FAIL: switch chaser first step should not warn")
		return false
	if chase.pursuit_streak != 1 or chase.current_pursuit_chaser_id != red2.id:
		push_error("FAIL: switch chaser should reset streak=1 new id got s=%d id=%d want %d" % [chase.pursuit_streak, chase.current_pursuit_chaser_id, red2.id])
		return false
	print("SWITCH_CHASER_RESETS_OK")
	return true

func _test_warning_label() -> bool:
	if MangqiChaseDelay.warning_label(1) != "長捉警告（1/3）":
		push_error("FAIL: label 1")
		return false
	if MangqiChaseDelay.warning_label(2) != "長捉警告（2/3）":
		push_error("FAIL: label 2")
		return false
	if "追遲" in MangqiChaseDelay.warning_label(3):
		push_error("FAIL: must not say 追遲")
		return false
	print("WARNING_LABEL_OK")
	return true
