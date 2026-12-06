## Headless smoke for 立體盲棋 stack rules (MAX5 / VCAPTURE / landing / same-layer climb / enemy step ≥ / dual 移動·吃).
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SMOKE_STACK_BEGIN")
	assert(MangqiStackBoard.MAX_STACK == 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var rules := MangqiStackRules.new()
	rules.start_new(rng)
	assert(rules.board.count_all_on_board() == 32)
	for x in 4:
		for y in 4:
			assert(rules.board.height_at(x, y) == 2)
	var flips: Array = rules.get_legal_moves()
	assert(not flips.is_empty())
	for m in flips:
		assert((m as MangqiStackMove).is_flip())
	var first: MangqiStackMove = flips[0]
	assert(rules.try_apply(first))
	assert(rules.color_assigned)
	assert(rules.plies_played == 1)

	_test_only_tops_move()
	_test_same_height_dual_choice()
	_test_step_same_layer_only()
	_test_step_enemy_outrank()
	_test_peer_climb_onto_lower()
	_test_vertical_capture()
	_test_height_limits()
	_test_max_stack_five()
	_test_landing_constraint()
	_test_low2_step_only()

	# Play until someone wins or many plies with AI-ish random.
	var ai := MangqiStackAi.new()
	ai.rng.seed = 7
	var guard := 0
	rules = MangqiStackRules.new()
	rules.start_new(rng)
	while not rules.is_finished() and guard < 400:
		var mv: MangqiStackMove = ai.choose_move(rules)
		if mv == null:
			break
		if not rules.try_apply(mv):
			print("SMOKE_STACK_FAIL_APPLY ", mv.kind, " ", mv.from_x, mv.from_y, "->", mv.to_x, mv.to_y)
			quit(1)
			return
		guard += 1
		for x in 4:
			for y in 4:
				assert(rules.board.height_at(x, y) <= MangqiStackBoard.MAX_STACK)
	print("SMOKE_STACK_PLIES ", rules.plies_played, " outcome=", rules.outcome, " guard=", guard)
	# Session PvAI one human move then AI
	var session := MangqiStackSession.new()
	session.rng.seed = 99
	session.start(MangqiStackSession.Mode.PVAI)
	var fm: MangqiStackMove = session.rules.get_legal_moves()[0]
	assert(session.try_player_move(fm))
	assert(not session.is_human_turn() or session.mode == MangqiStackSession.Mode.HOTSEAT)
	if not session.is_finished() and not session.is_human_turn():
		assert(session.do_ai_move())
	# UI script loads
	var ui_script: Script = load("res://scripts/ui/stack_main_ui.gd")
	assert(ui_script != null)
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	assert(home_script != null)
	var view_script: Script = load("res://scripts/ui/stack_board_view.gd")
	assert(view_script != null)
	print("SMOKE_STACK_OK")
	quit(0)

## Build a tiny board: only tops ever leave stacks; buried stays.
func _test_only_tops_move() -> void:
	var r := MangqiStackRules.new()
	r.board.clear()
	MangqiPiece.reset_id_counter()
	var bottom := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)
	var top_p := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var enemy := MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true)
	r.board.push_top(0, 0, bottom)
	r.board.push_top(0, 0, top_p)
	r.board.push_top(1, 0, enemy)
	r.color_assigned = true
	r.side_to_move = MangqiPiece.ColorSide.RED
	r.plies_played = 2
	# heights: src=2 dest=1 → capture ok (low-1); STEP also ok (同層落地 climb)
	assert(MangqiCaptureRules.can_capture(top_p, enemy))
	var cap := MangqiStackMove.new(MangqiStackMove.Kind.CAPTURE, 0, 0, 1, 0)
	assert(r.is_legal(cap))
	var step := MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)
	assert(r.is_legal(step))  # 低1可踏（同層落地）
	assert(r.try_apply(cap))
	assert(r.board.height_at(0, 0) == 1)
	assert(r.board.top_at(0, 0) == bottom)
	assert(r.board.height_at(1, 0) == 1)
	assert(r.board.top_at(1, 0) == top_p)
	assert(not enemy.is_on_board)
	print("SMOKE_STACK_ONLY_TOPS_OK")

## Same height + 己等級＞敵: both CAPTURE and STEP legal (dual choice → UI 移動/吃).
func _test_same_height_dual_choice() -> void:
	var r := MangqiStackRules.new()
	r.board.clear()
	MangqiPiece.reset_id_counter()
	var a := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var b := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true)
	r.board.push_top(0, 0, a)
	r.board.push_top(1, 0, b)
	assert(r.board.height_at(0, 0) == 1)
	assert(r.board.height_at(1, 0) == 1)
	r.color_assigned = true
	r.side_to_move = MangqiPiece.ColorSide.RED
	r.plies_played = 2
	var step := MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)
	var cap := MangqiStackMove.new(MangqiStackMove.Kind.CAPTURE, 0, 0, 1, 0)
	assert(r.is_legal(step))
	assert(r.is_legal(cap))  # dual choice
	assert(r.try_apply(step))
	assert(r.board.height_at(0, 0) == 0)
	assert(r.board.height_at(1, 0) == 2)
	assert(r.board.stack_at(1, 0)[0] == b)
	assert(r.board.top_at(1, 0) == a)
	assert(b.is_on_board)
	print("SMOKE_STACK_DUAL_CHOICE_OK")

## 踏爬：同層或旁格低一層（同層落地）；同層己／暗可踏；低2敵可踏（例外）.
func _test_step_same_layer_only() -> void:
	# Enemy low-1: STEP ok if equal-or-stronger + CAPTURE dual
	var r := MangqiStackRules.new()
	r.board.clear()
	MangqiPiece.reset_id_counter()
	r.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var atk := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	r.board.push_top(0, 0, atk)  # h=2
	var ene := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true)
	r.board.push_top(1, 0, ene)  # h=1
	r.color_assigned = true
	r.side_to_move = MangqiPiece.ColorSide.RED
	r.plies_played = 2
	assert(MangqiCaptureRules.outranks_or_equal(atk, ene))
	assert(r.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	assert(r.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.CAPTURE, 0, 0, 1, 0)))
	# Own same layer → STEP
	var ro := MangqiStackRules.new()
	ro.board.clear()
	MangqiPiece.reset_id_counter()
	var a := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true)
	var own_same := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)
	ro.board.push_top(0, 0, a)
	ro.board.push_top(1, 0, own_same)  # both h=1
	ro.color_assigned = true
	ro.side_to_move = MangqiPiece.ColorSide.RED
	ro.plies_played = 2
	assert(ro.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	# Own low-1 → STEP (同層落地); not DESCEND
	var rl := MangqiStackRules.new()
	rl.board.clear()
	MangqiPiece.reset_id_counter()
	rl.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var top2 := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true)
	rl.board.push_top(0, 0, top2)  # h=2
	var own_low := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)
	rl.board.push_top(1, 0, own_low)  # h=1 = src-1 → land at 2
	rl.color_assigned = true
	rl.side_to_move = MangqiPiece.ColorSide.RED
	rl.plies_played = 2
	assert(rl.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	assert(not rl.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.DESCEND, 0, 0, 1, 0)))
	print("SMOKE_STACK_STEP_SAME_LAYER_OK")

## 踏敵須等級≥己（相等或更大）；更小不可踏；同級／更大 → 雙選。
func _test_step_enemy_outrank() -> void:
	# Equal rank same layer (t620): 互吃 → CAPTURE+STEP 並存（部分覆寫 11-22）
	var req := MangqiStackRules.new()
	req.board.clear()
	MangqiPiece.reset_id_counter()
	var a := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true)
	var b := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true)
	req.board.push_top(0, 0, a)
	req.board.push_top(1, 0, b)
	req.color_assigned = true
	req.side_to_move = MangqiPiece.ColorSide.RED
	req.plies_played = 2
	assert(req.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.CAPTURE, 0, 0, 1, 0)))
	assert(req.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	# Weaker vs stronger: neither CAPTURE nor STEP (馬 vs 車)
	var rw := MangqiStackRules.new()
	rw.board.clear()
	MangqiPiece.reset_id_counter()
	var weak := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true)
	var strong := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true)
	rw.board.push_top(0, 0, weak)
	rw.board.push_top(1, 0, strong)
	rw.color_assigned = true
	rw.side_to_move = MangqiPiece.ColorSide.RED
	rw.plies_played = 2
	assert(not rw.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.CAPTURE, 0, 0, 1, 0)))
	assert(not rw.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	# Stronger same layer: dual CAPTURE + STEP
	var rs := MangqiStackRules.new()
	rs.board.clear()
	MangqiPiece.reset_id_counter()
	var big := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var small := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true)
	rs.board.push_top(0, 0, big)
	rs.board.push_top(1, 0, small)
	rs.color_assigned = true
	rs.side_to_move = MangqiPiece.ColorSide.RED
	rs.plies_played = 2
	assert(rs.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.CAPTURE, 0, 0, 1, 0)))
	assert(rs.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	print("SMOKE_STACK_STEP_ENEMY_OUTRANK_OK")

## (1) src h=3 onto adj dark top h=2 → STEP land at 3; (2) own any size; enemy needs ≥.
func _test_peer_climb_onto_lower() -> void:
	# Dark at dest h=2, own top h=3 → STEP
	var r := MangqiStackRules.new()
	r.board.clear()
	MangqiPiece.reset_id_counter()
	r.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var top3 := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true)
	r.board.push_top(0, 0, top3)  # h=3
	r.board.push_top(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	var dark := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, false)  # dark top h=2
	r.board.push_top(1, 0, dark)
	r.color_assigned = true
	r.side_to_move = MangqiPiece.ColorSide.RED
	r.plies_played = 2
	assert(r.board.height_at(0, 0) == 3)
	assert(r.board.height_at(1, 0) == 2)
	assert(r.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	assert(r.try_apply(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	assert(r.board.height_at(1, 0) == 3)
	assert(r.board.top_at(1, 0) == top3)
	assert(not dark.is_revealed)
	# Own weaker onto own stronger low-1: OK (踏己不限大小)
	var ro := MangqiStackRules.new()
	ro.board.clear()
	MangqiPiece.reset_id_counter()
	ro.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	var src_small := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)
	ro.board.push_top(0, 0, src_small)  # h=2
	var own_ch := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	ro.board.push_top(1, 0, own_ch)  # h=1
	ro.color_assigned = true
	ro.side_to_move = MangqiPiece.ColorSide.RED
	ro.plies_played = 2
	assert(ro.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	# Enemy weaker: cannot STEP (馬 cannot 踏 車)
	var rw := MangqiStackRules.new()
	rw.board.clear()
	MangqiPiece.reset_id_counter()
	rw.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var horse := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true)
	rw.board.push_top(0, 0, horse)  # h=2
	var chariot := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true)
	rw.board.push_top(1, 0, chariot)  # h=1
	rw.color_assigned = true
	rw.side_to_move = MangqiPiece.ColorSide.RED
	rw.plies_played = 2
	assert(not rw.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	assert(not rw.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.CAPTURE, 0, 0, 1, 0)))
	print("SMOKE_STACK_PEER_CLIMB_OK")

## Vertical capture: same cell, remove enemy under own top; top stays; below stays.
func _test_vertical_capture() -> void:
	var r := MangqiStackRules.new()
	r.board.clear()
	MangqiPiece.reset_id_counter()
	var deep := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true)
	var mid := MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true)
	var top_p := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	r.board.push_top(0, 0, deep)
	r.board.push_top(0, 0, mid)
	r.board.push_top(0, 0, top_p)
	r.color_assigned = true
	r.side_to_move = MangqiPiece.ColorSide.RED
	r.plies_played = 2
	var vcap := MangqiStackMove.new(MangqiStackMove.Kind.VCAPTURE, 0, 0, 0, 0)
	assert(r.is_legal(vcap))
	assert(r.try_apply(vcap))
	assert(r.board.height_at(0, 0) == 2)
	assert(r.board.top_at(0, 0) == top_p)
	assert(r.board.stack_at(0, 0)[0] == deep)
	assert(not mid.is_on_board)
	assert(deep.is_on_board)
	assert(top_p.is_on_board)
	# Cannot VCAPTURE if below is own
	var r2 := MangqiStackRules.new()
	r2.board.clear()
	MangqiPiece.reset_id_counter()
	var own_mid := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)
	var top2 := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	r2.board.push_top(1, 1, own_mid)
	r2.board.push_top(1, 1, top2)
	r2.color_assigned = true
	r2.side_to_move = MangqiPiece.ColorSide.RED
	r2.plies_played = 2
	assert(not r2.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.VCAPTURE, 1, 1, 1, 1)))
	print("SMOKE_STACK_VCAPTURE_OK")

## Adjacent capture only when dest_h in {src_h, src_h-1}; low-2 no capture.
func _test_height_limits() -> void:
	# Board A: src h=3; adj low-by-2 and high-by-1 → both illegal to capture
	var r := MangqiStackRules.new()
	r.board.clear()
	MangqiPiece.reset_id_counter()
	r.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var atk := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	r.board.push_top(0, 0, atk)
	var low := MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true)
	r.board.push_top(1, 0, low)  # h=1 = src-2
	r.board.push_top(0, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	r.board.push_top(0, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	r.board.push_top(0, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	var high := MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true)
	r.board.push_top(0, 1, high)  # h=4 = src+1
	r.color_assigned = true
	r.side_to_move = MangqiPiece.ColorSide.RED
	r.plies_played = 2
	assert(r.board.height_at(0, 0) == 3)
	assert(r.board.height_at(1, 0) == 1)
	assert(r.board.height_at(0, 1) == 4)
	assert(not r.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.CAPTURE, 0, 0, 1, 0)))
	assert(not r.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.CAPTURE, 0, 0, 0, 1)))
	# low-2 enemy → STEP ok (landing dest+1=2=src-1), no rank needed
	assert(r.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	# Board B: same height adjacent → capture+step dual
	var rs := MangqiStackRules.new()
	rs.board.clear()
	MangqiPiece.reset_id_counter()
	rs.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var atks := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	rs.board.push_top(0, 0, atks)  # h=2
	rs.board.push_top(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	var same := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true)
	rs.board.push_top(1, 0, same)  # h=2
	rs.color_assigned = true
	rs.side_to_move = MangqiPiece.ColorSide.RED
	rs.plies_played = 2
	assert(rs.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.CAPTURE, 0, 0, 1, 0)))
	assert(rs.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	# Board C: low-1 adjacent → capture + STEP dual (同層落地)
	var r2 := MangqiStackRules.new()
	r2.board.clear()
	MangqiPiece.reset_id_counter()
	r2.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var atk2 := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	r2.board.push_top(0, 0, atk2)  # h=2
	var mid_h := MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true)
	r2.board.push_top(1, 0, mid_h)  # h=1 = src-1
	r2.color_assigned = true
	r2.side_to_move = MangqiPiece.ColorSide.RED
	r2.plies_played = 2
	assert(r2.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.CAPTURE, 0, 0, 1, 0)))
	assert(r2.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))  # 低1可踏
	print("SMOKE_STACK_HEIGHT_OK")

func _test_max_stack_five() -> void:
	var b := MangqiStackBoard.new()
	b.clear()
	MangqiPiece.reset_id_counter()
	for i in 5:
		assert(b.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)))
	assert(b.height_at(0, 0) == 5)
	assert(not b.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)))
	print("SMOKE_STACK_MAX5_OK")

## Cross-layer landing: final height must be max(1, src_h-1); same-layer exempt.
func _test_landing_constraint() -> void:
	assert(MangqiStackRules.target_final_height(1) == 1)
	assert(MangqiStackRules.target_final_height(3) == 2)
	assert(MangqiStackRules.landing_ok(3, 3, 4))  # same-layer climb exempt
	assert(MangqiStackRules.landing_ok(3, 1, 2))  # low-2 step
	assert(not MangqiStackRules.landing_ok(3, 0, 1))  # too low
	assert(MangqiStackRules.landing_ok(3, 2, 2))  # low-1 capture final=dest_h
	assert(MangqiStackRules.landing_ok(3, 2, 3))  # climb onto low-1 → same-layer land
	# src=3 descend onto h=1 (own) → final 2 OK; onto h=2 → STEP (同層落地) not DESCEND
	var r := MangqiStackRules.new()
	r.board.clear()
	MangqiPiece.reset_id_counter()
	r.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var top3 := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true)
	r.board.push_top(0, 0, top3)  # h=3
	r.board.push_top(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))  # h=1
	r.board.push_top(0, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(0, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))  # h=2
	r.color_assigned = true
	r.side_to_move = MangqiPiece.ColorSide.RED
	r.plies_played = 2
	assert(r.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.DESCEND, 0, 0, 1, 0)))
	assert(not r.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.DESCEND, 0, 0, 0, 1)))
	assert(r.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 0, 1)))
	assert(r.try_apply(MangqiStackMove.new(MangqiStackMove.Kind.DESCEND, 0, 0, 1, 0)))
	assert(r.board.height_at(1, 0) == 2)
	assert(r.board.top_at(1, 0) == top3)
	print("SMOKE_STACK_LANDING_OK")

## Low-2 enemy: STEP only (push on top, no kill); not CAPTURE; full stack blocks.
func _test_low2_step_only() -> void:
	var r := MangqiStackRules.new()
	r.board.clear()
	MangqiPiece.reset_id_counter()
	# 低2 仍可踏「不能吃自己」的敵明子（車踏兵）；不能踏能吃自己的（兵踏車，見下）。
	r.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	r.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var atk := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	r.board.push_top(0, 0, atk)  # h=3
	var ene := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true)
	r.board.push_top(1, 0, ene)  # h=1 = src-2；兵不能吃車
	r.color_assigned = true
	r.side_to_move = MangqiPiece.ColorSide.RED
	r.plies_played = 2
	assert(not r.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.CAPTURE, 0, 0, 1, 0)))
	assert(r.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	# 對照：低2 兵不可踏對方車（車能吃兵）
	var rban := MangqiStackRules.new()
	rban.board.clear()
	MangqiPiece.reset_id_counter()
	rban.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	rban.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	rban.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	rban.board.push_top(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	rban.color_assigned = true
	rban.side_to_move = MangqiPiece.ColorSide.RED
	rban.plies_played = 2
	assert(not rban.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	assert(r.try_apply(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	assert(ene.is_on_board)
	assert(r.board.height_at(1, 0) == 2)
	assert(r.board.top_at(1, 0) == atk)
	assert(r.board.stack_at(1, 0)[0] == ene)
	# Full stack (5) blocks low2 step
	var rf := MangqiStackRules.new()
	rf.board.clear()
	MangqiPiece.reset_id_counter()
	for _i in 3:
		rf.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var atk2 := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	# rebuild: need src h=3, dest h=1 with room — already tested; now dest at 5
	rf.board.clear()
	MangqiPiece.reset_id_counter()
	rf.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	rf.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var big := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	rf.board.push_top(0, 0, big)  # h=3
	for _i in 5:
		rf.board.push_top(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	# dest h=5, but low-2 needs dest=1; use dest h=1 full? MAX=5 so h=1 has room.
	# Instead: src=5, dest=3 (=src-2) but dest full at 5 — use src=4 dest=2 with dest already 5? 
	# Simpler: src h=3, dest h=1 but manually set dest to height 5 then check no STEP
	rf.board.clear()
	MangqiPiece.reset_id_counter()
	for _i in 2:
		rf.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var top := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	rf.board.push_top(0, 0, top)  # h=3
	for _i in 5:
		rf.board.push_top(1, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	# dest=5, src-2 would be 1 — dest is 5 not <=1, so not low2 path. Need dest_h=1 with no room — impossible at h=1.
	# Room check: dest_h < MAX. For dest_h=src-2=1, room always true unless MAX=1.
	# Test src=5, dest=3 (=src-2), dest already at 5 → no room
	rf.board.clear()
	MangqiPiece.reset_id_counter()
	for _i in 4:
		rf.board.push_top(0, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var t5 := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	rf.board.push_top(0, 0, t5)  # h=5
	for _i in 5:
		rf.board.push_top(1, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))  # h=5 full
	rf.color_assigned = true
	rf.side_to_move = MangqiPiece.ColorSide.RED
	rf.plies_played = 2
	assert(rf.board.height_at(0, 0) == 5)
	assert(rf.board.height_at(1, 0) == 5)
	assert(not rf.is_legal(MangqiStackMove.new(MangqiStackMove.Kind.STEP, 0, 0, 1, 0)))
	print("SMOKE_STACK_LOW2_STEP_OK")
