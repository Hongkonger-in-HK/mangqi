## Headless check: four-mode status prompt follows half + legal actions.
extends SceneTree

const FourUI = preload("res://scripts/ui/four_main_ui.gd")

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error("SMOKE_FOUR_STATUS_FAIL: " + msg)
	print("SMOKE_FOUR_STATUS_FAIL: " + msg)
	quit(1)

func _rng(seed: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r

func _run() -> void:
	# 1) Opening: left half, only flips
	var r1 := MangqiFourMatchRules.new()
	r1.start_new_match(_rng(101))
	var s1: String = FourUI.action_status_text(r1)
	print("STATUS_OPENING ", s1)
	if s1 != "":
		_fail("opening teaching prompt removed; expected empty, got %s" % s1)
		return
	if r1.current_half() != MangqiFourMatchRules.Half.LEFT:
		_fail("opening half not LEFT")
		return

	# 2) Right half, only flips (all dark on right; colors already assigned)
	var r2 := MangqiFourMatchRules.new()
	r2.start_new_match(_rng(102))
	r2.board.clear()
	# Fill right half with hidden pieces; left empty of actables.
	for x in [4, 5, 6, 7]:
		for y in MangqiBoard.HEIGHT:
			r2.board.set_piece(x, y, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED if (x + y) % 2 == 0 else MangqiPiece.ColorSide.BLACK, false))
	# Keep a couple revealed elsewhere so wipe-win does not apply oddly — use right hiddens only.
	r2.colors_assigned = true
	r2.player_color = MangqiPiece.ColorSide.RED
	r2.opponent_color = MangqiPiece.ColorSide.BLACK
	r2.plies_played = 4
	r2.phase = MangqiFourMatchRules.Phase.PLAYER_RIGHT
	var legal2: Array = r2.get_legal_moves()
	var only_flip2 := true
	for m in legal2:
		if not (m as MangqiMove).is_flip:
			only_flip2 = false
			break
	if legal2.is_empty() or not only_flip2:
		_fail("right setup should be flip-only legal=%d only_flip=%s" % [legal2.size(), only_flip2])
		return
	var s2: String = FourUI.action_status_text(r2)
	print("STATUS_RIGHT_FLIP ", s2)
	if s2 != "":
		_fail("right flip teaching prompt removed; expected empty, got %s" % s2)
		return

	# 3) No flip, only move or capture on left
	var r3 := MangqiFourMatchRules.new()
	r3.start_new_match(_rng(103))
	r3.board.clear()
	var red := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var blk := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true)
	var blk2 := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true)
	r3.board.set_piece(1, 1, red)
	r3.board.set_piece(2, 1, blk)  # capturable adjacent
	r3.board.set_piece(6, 2, blk2)  # survivor so match continues after one cap
	r3.colors_assigned = true
	r3.player_color = MangqiPiece.ColorSide.RED
	r3.opponent_color = MangqiPiece.ColorSide.BLACK
	r3.plies_played = 4
	r3.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	var legal3: Array = r3.get_legal_moves()
	var has_flip3 := false
	var has_cap3 := false
	var has_move3 := false
	for m in legal3:
		var mv: MangqiMove = m
		if mv.is_flip:
			has_flip3 = true
		elif mv.is_capture:
			has_cap3 = true
		else:
			has_move3 = true
	if has_flip3 or legal3.is_empty():
		_fail("move/cap setup still has flip or empty legal flip=%s n=%d" % [has_flip3, legal3.size()])
		return
	var s3: String = FourUI.action_status_text(r3)
	print("STATUS_MOVE_OR_CAP ", s3)
	if s3 != "":
		_fail("move/cap teaching prompt removed; expected empty, got %s (cap=%s move=%s)" % [s3, has_cap3, has_move3])
		return

	print("SMOKE_FOUR_STATUS_OK")
	quit(0)
