## Headless smoke for independent four-player mode. Prints SMOKE_FOUR_OK on success.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error("SMOKE_FOUR_FAIL: " + msg)
	print("SMOKE_FOUR_FAIL")
	quit(1)

func _rng(seed: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r

func _run() -> void:
	if not _test_opening():
		return
	if not _test_first_flip_left_only():
		return
	if not _test_right_piece_rejected_on_left_turn():
		return
	if not _test_no_cross_while_uncleared():
		return
	if not _test_cross_after_cleared():
		return
	if not _test_right_cross_own_hidden():
		return
	if not _test_right_blocked_by_opp():
		return
	if not _test_left_cross_own_hidden():
		return
	if not _test_jacky_right_pawn_river():
		return
	if not _test_wipe_all_wins():
		return
	if not _test_pass_when_no_legal():
		return
	if not _test_four_cast_and_skills():
		return
	if not _test_color_label():
		return
	if not _test_chase_banner_and_loss():
		return
	if not _test_draw_third_ends():
		return
	if not _test_elo_once():
		return
	if not _test_no_recross_other_may_cross():
		return
	if not _test_coop_reinforce_no_takeover():
		return
	if not _test_versus_takeover_after_cross():
		return
	if not _test_four_both_zero_not_draw():
		return
	if not _test_solo_school_cast_kept():
		return
	print("SMOKE_FOUR_OK")
	quit(0)

func _test_opening() -> bool:
	for seed in [1, 2, 7, 42]:
		var rules := MangqiFourMatchRules.new()
		rules.start_new_match(_rng(seed))
		var n_pieces := 0
		var n_rev := 0
		for x in MangqiBoard.WIDTH:
			for y in MangqiBoard.HEIGHT:
				var p: MangqiPiece = rules.board.get_piece(x, y)
				if p != null and p.is_on_board:
					n_pieces += 1
					if p.is_revealed:
						n_rev += 1
		if n_pieces != 32 or n_rev != 0:
			_fail("opening pieces=%d revealed=%d seed=%d" % [n_pieces, n_rev, seed])
			return false
		if rules.divider_label != "楚河" and rules.divider_label != "漢界":
			_fail("divider=%s seed=%d" % [rules.divider_label, seed])
			return false
		if rules.phase != MangqiFourMatchRules.Phase.PLAYER_LEFT:
			_fail("opening phase not PLAYER_LEFT")
			return false
	# Both labels reachable
	var seen := {}
	for seed in range(1, 80):
		var rules2 := MangqiFourMatchRules.new()
		rules2.start_new_match(_rng(seed))
		seen[rules2.divider_label] = true
	if not seen.has("楚河") or not seen.has("漢界"):
		_fail("divider labels not both seen: %s" % str(seen))
		return false
	print("FOUR_OPENING_OK")
	return true

func _test_first_flip_left_only() -> bool:
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(11))
	# Right-half flip must be rejected on opening.
	var right_flip := MangqiMove.new(5, 1, 5, 1, true)
	if rules.try_play_move(right_flip):
		_fail("right-half flip accepted on opening")
		return false
	# Non-flip rejected.
	var move := MangqiMove.new(0, 0, 1, 0)
	if rules.try_play_move(move):
		_fail("non-flip accepted on opening")
		return false
	# Left flip OK.
	var left_flip := MangqiMove.new(1, 1, 1, 1, true)
	if not rules.is_legal(left_flip):
		# find any left hidden
		left_flip = null
		for x in [0, 1, 2, 3]:
			for y in MangqiBoard.HEIGHT:
				var p: MangqiPiece = rules.board.get_piece(x, y)
				if p != null and not p.is_revealed:
					left_flip = MangqiMove.new(x, y, x, y, true)
					break
			if left_flip != null:
				break
	if left_flip == null or not rules.try_play_move(left_flip):
		_fail("left flip rejected")
		return false
	if not rules.colors_assigned or rules.player_color < 0:
		_fail("first flip did not assign color")
		return false
	var flipped: MangqiPiece = rules.board.get_piece(left_flip.from_x, left_flip.from_y)
	if flipped == null or int(flipped.color) != rules.player_color:
		_fail("player_color != first flip color")
		return false
	# After player left, phase should be opp left (or further if pass).
	if rules.phase == MangqiFourMatchRules.Phase.PLAYER_LEFT and rules.last_pass_count == 0:
		_fail("phase did not advance after first flip")
		return false
	print("FOUR_FIRST_FLIP_OK")
	return true

func _test_right_piece_rejected_on_left_turn() -> bool:
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(21))
	# Force a known board: clear all, place revealed player pieces on right only.
	rules.board.clear()
	var red := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var black := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true)
	rules.board.set_piece(5, 1, red)  # right half
	rules.board.set_piece(6, 1, black)
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 2
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	# Moving the right-half red piece on a left turn must fail.
	var bad := MangqiMove.new(5, 1, 5, 2)
	if rules.is_legal(bad) or rules.try_play_move(bad):
		_fail("right-half piece move accepted on left turn")
		return false
	print("FOUR_HALF_GATE_OK")
	return true

func _test_no_cross_while_uncleared() -> bool:
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(31))
	rules.board.clear()
	# Left half: red revealed on col3 + hidden enemy → not cleared.
	var red := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var hid := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false)
	rules.board.set_piece(3, 1, red)
	rules.board.set_piece(2, 1, hid)
	# Right destination empty at col4.
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 4
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	var cross := MangqiMove.new(3, 1, 4, 1)
	if rules.is_legal(cross) or rules.try_play_move(cross):
		_fail("cross accepted while hidden remains on left")
		return false
	# Replace hidden with revealed enemy — still blocked.
	rules.board.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	if rules.is_legal(cross) or rules.try_play_move(cross):
		_fail("cross accepted while enemy remains on left")
		return false
	print("FOUR_NO_CROSS_OK")
	return true

func _test_cross_after_cleared() -> bool:
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(41))
	rules.board.clear()
	# Left half only own revealed pieces → cleared for red.
	var red := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var red2 := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true)
	rules.board.set_piece(3, 1, red)
	rules.board.set_piece(1, 2, red2)
	# Right has something so game continues.
	var blk := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true)
	rules.board.set_piece(6, 1, blk)
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 4
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	if not rules.half_cleared_for(MangqiPiece.ColorSide.RED, MangqiFourMatchRules.Half.LEFT):
		_fail("left should be cleared for red")
		return false
	var cross := MangqiMove.new(3, 1, 4, 1)
	if not rules.is_legal(cross):
		_fail("cross should be legal after left cleared")
		return false
	if not rules.try_play_move(cross):
		_fail("cross try_play failed after cleared")
		return false
	if rules.board.get_piece(4, 1) == null or rules.board.get_piece(3, 1) != null:
		_fail("cross did not relocate piece")
		return false
	print("FOUR_CROSS_OK")
	return true

func _test_wipe_all_wins() -> bool:
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(51))
	rules.board.clear()
	var red := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var blk := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true)
	rules.board.set_piece(1, 1, red)
	rules.board.set_piece(2, 1, blk)
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 4
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	var cap := MangqiMove.new(1, 1, 2, 1, false, true)
	if not rules.try_play_move(cap):
		_fail("capture to wipe failed")
		return false
	if rules.get_outcome() != MangqiWinCondition.Outcome.RED_WIN:
		_fail("expected RED_WIN after wiping all black, got %d" % rules.get_outcome())
		return false
	# Emptying one half alone does not end — already only one half had pieces; also check
	# that having pieces on both halves and clearing one half does not win.
	var rules2 := MangqiFourMatchRules.new()
	rules2.start_new_match(_rng(52))
	rules2.board.clear()
	var r1 := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var b1 := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true)
	var b2 := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true)
	rules2.board.set_piece(1, 1, r1)
	rules2.board.set_piece(2, 1, b1)  # left black
	rules2.board.set_piece(6, 1, b2)  # right black remains
	rules2.colors_assigned = true
	rules2.player_color = MangqiPiece.ColorSide.RED
	rules2.opponent_color = MangqiPiece.ColorSide.BLACK
	rules2.plies_played = 4
	rules2.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	var cap2 := MangqiMove.new(1, 1, 2, 1, false, true)
	if not rules2.try_play_move(cap2):
		_fail("partial wipe capture failed")
		return false
	if rules2.get_outcome() != MangqiWinCondition.Outcome.NONE:
		_fail("wiping one half should not end match")
		return false
	print("FOUR_WIPE_OK")
	return true

func _test_pass_when_no_legal() -> bool:
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(61))
	rules.board.clear()
	# Player left phase but player has no pieces/actions on left; only right has player's piece.
	var red := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var blk := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true)
	rules.board.set_piece(5, 1, red)  # player on right only
	rules.board.set_piece(6, 2, blk)
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 4
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	var n := rules.resolve_passes()
	if n <= 0:
		_fail("expected pass when no legal on left")
		return false
	if rules.is_finished():
		_fail("pass must not end the game")
		return false
	# Should have advanced off PLAYER_LEFT.
	if rules.phase == MangqiFourMatchRules.Phase.PLAYER_LEFT:
		_fail("still on PLAYER_LEFT after pass")
		return false
	print("FOUR_PASS_OK")
	return true

func _prep_colored(rules: MangqiFourMatchRules, phase: int) -> void:
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 4
	rules.phase = phase

func _test_right_cross_own_hidden() -> bool:
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(71))
	rules.board.clear()
	# Right half: own revealed on the bank, own hidden still there, no opponent piece.
	rules.board.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(6, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	# Left keeps an opponent so the match does not end, and blocks an immediate cross-back.
	rules.board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	_prep_colored(rules, MangqiFourMatchRules.Phase.PLAYER_RIGHT)
	if not rules.half_cleared_for(MangqiPiece.ColorSide.RED, MangqiFourMatchRules.Half.RIGHT):
		_fail("right should be clear despite own hidden")
		return false
	var cross := MangqiMove.new(4, 1, 3, 1)
	if not rules.is_legal(cross) or not rules.try_play_move(cross):
		_fail("right cross rejected after opponent cleared")
		return false
	var moved: MangqiPiece = rules.board.get_piece(3, 1)
	if moved == null or moved.type != MangqiPiece.Type.CHARIOT or rules.board.get_piece(4, 1) != null:
		_fail("right cross did not enter left half")
		return false
	if not rules.is_on_half(3, MangqiFourMatchRules.Half.LEFT):
		_fail("crossed piece not counted on left")
		return false
	var own_dark: MangqiPiece = rules.board.get_piece(6, 2)
	if own_dark == null or own_dark.is_revealed:
		_fail("own hidden should remain")
		return false
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_RIGHT
	var slide := MangqiMove.new(3, 1, 3, 2)
	if rules.is_legal(slide):
		_fail("right-half turn moved a piece now on the left")
		return false
	for m in rules.get_legal_moves():
		if int(m.from_x) <= 3:
			_fail("right-half legal list included left piece")
			return false
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	if not rules.is_legal(slide):
		_fail("left-half turn should move the crossed piece")
		return false
	# Opponent still on the left: cannot cross back yet.
	var back := MangqiMove.new(3, 1, 4, 1)
	if rules.is_legal(back):
		_fail("cross back allowed while left still has an opponent")
		return false
	print("四人_右半清光_可過河 己方暗子仍在 過河後算左半 右半回合不可動 左半回合可動")
	return true

func _test_right_blocked_by_opp() -> bool:
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(72))
	rules.board.clear()
	rules.board.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(6, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	rules.board.set_piece(5, 2, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, false))
	rules.board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	_prep_colored(rules, MangqiFourMatchRules.Phase.PLAYER_RIGHT)
	var cross := MangqiMove.new(4, 1, 3, 1)
	if rules.is_legal(cross) or rules.try_play_move(cross):
		_fail("right cross accepted while hidden opponent remains")
		return false
	if rules.board.get_piece(4, 1) == null or rules.board.get_piece(3, 1) != null:
		_fail("blocked cross mutated the board")
		return false
	print("四人_右半仍有對手子_不能過 含對手暗子")
	return true

func _test_left_cross_own_hidden() -> bool:
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(73))
	rules.board.clear()
	rules.board.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	rules.board.set_piece(6, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	_prep_colored(rules, MangqiFourMatchRules.Phase.PLAYER_LEFT)
	if not rules.half_cleared_for(MangqiPiece.ColorSide.RED, MangqiFourMatchRules.Half.LEFT):
		_fail("left should be clear despite own hidden")
		return false
	var cross := MangqiMove.new(3, 1, 4, 1)
	if not rules.is_legal(cross) or not rules.try_play_move(cross):
		_fail("left cross rejected after opponent cleared")
		return false
	var moved: MangqiPiece = rules.board.get_piece(4, 1)
	if moved == null or moved.type != MangqiPiece.Type.CHARIOT or not rules.is_on_half(4, MangqiFourMatchRules.Half.RIGHT):
		_fail("left cross did not enter right half")
		return false
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	if rules.is_legal(MangqiMove.new(4, 1, 4, 2)):
		_fail("left turn moved a piece now on the right")
		return false
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_RIGHT
	if not rules.is_legal(MangqiMove.new(4, 1, 4, 2)):
		_fail("right turn should move the piece that crossed from the left")
		return false
	print("四人_左半清光_可過河 己方暗子仍在 過河後算右半")
	return true

func _test_jacky_right_pawn_river() -> bool:
	# Approximate the reported board: player right, red pawn on col4 bottom,
	# empty col3 same rank, right half has no opponent (own hidden ok),
	# left half has a revealed opponent plus hidden pieces.
	var y := 3
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(84))
	rules.board.clear()
	rules.board.set_piece(4, y, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(5, y, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(6, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	rules.board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	rules.board.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	rules.board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	rules.board.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, false))
	_prep_colored(rules, MangqiFourMatchRules.Phase.PLAYER_RIGHT)
	if rules.board.get_piece(3, y) != null:
		_fail("river neighbor should start empty")
		return false
	if not rules.half_cleared_for(MangqiPiece.ColorSide.RED, MangqiFourMatchRules.Half.RIGHT):
		_fail("right half treated left or own pieces as blockers")
		return false
	var cross := MangqiMove.new(4, y, 3, y)
	if not rules.is_legal(cross):
		_fail("pawn cross (4,%d)->(3,%d) illegal" % [y, y])
		return false
	var found := false
	for m in rules.get_legal_moves():
		if int(m.from_x) == 4 and int(m.from_y) == y and int(m.to_x) == 3 and int(m.to_y) == y and not m.is_flip and not m.is_capture:
			found = true
	if not found:
		_fail("get_legal_moves missing pawn river step")
		return false
	if not rules.try_play_move(cross):
		_fail("try_play_move pawn cross failed")
		return false
	var moved: MangqiPiece = rules.board.get_piece(3, y)
	if moved == null or moved.type != MangqiPiece.Type.SOLDIER or int(moved.color) != MangqiPiece.ColorSide.RED:
		_fail("pawn did not land on left")
		return false
	if rules.board.get_piece(4, y) != null or not rules.is_on_half(3, MangqiFourMatchRules.Half.LEFT):
		_fail("pawn still on right or not counted on left")
		return false
	print("四人_右半無對手_鄰河紅卒可過河 (4,%d)→(3,%d) 已在左半 左半暗子未算進右半" % [y, y])

	var rules2 := MangqiFourMatchRules.new()
	rules2.start_new_match(_rng(85))
	rules2.board.clear()
	rules2.board.set_piece(4, y, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	rules2.board.set_piece(6, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, false))
	rules2.board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	_prep_colored(rules2, MangqiFourMatchRules.Phase.PLAYER_RIGHT)
	if rules2.half_cleared_for(MangqiPiece.ColorSide.RED, MangqiFourMatchRules.Half.RIGHT):
		_fail("right should stay blocked by opponent hidden")
		return false
	var blocked := MangqiMove.new(4, y, 3, y)
	if rules2.is_legal(blocked) or rules2.try_play_move(blocked):
		_fail("cross allowed while right still has opponent hidden")
		return false
	for m2 in rules2.get_legal_moves():
		if int(m2.from_x) == 4 and int(m2.to_x) == 3:
			_fail("legal list still contains river step")
			return false
	if rules2.board.get_piece(4, y) == null or rules2.board.get_piece(3, y) != null:
		_fail("blocked cross mutated the board")
		return false
	print("四人_右半仍有對手暗子_鄰河卒不可過河")
	return true


func _test_four_cast_and_skills() -> bool:
	var ids := [
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.LETIAN,
		MangqiCornerCast.Id.LONGGE,
	]
	var session := MangqiFourMatchSession.new()
	if not session.set_four_cast(ids):
		_fail("四個不重複角色應可選")
		return false
	var dup := [
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.LETIAN,
		MangqiCornerCast.Id.JINJIN,
	]
	if session.set_four_cast(dup):
		_fail("重複角色不應可選")
		return false
	if int(session.cast_ids[0]) != MangqiCornerCast.Id.JINJIN:
		_fail("重複選擇不應覆蓋已接受的四角")
		return false
	session.start_match(MangqiFourMatchSession.AiLevel.EASY, MangqiFourMatchSession.Mode.PVAI)
	var names := []
	for id in session.cast_ids:
		names.append(MangqiCornerCast.display_name(int(id)))
	print("四人選角可選四個不重複：%s" % "、".join(names))
	print("四人重複選擇被拒")
	var left_rt: MangqiCornerCastRuntime = session.runtime_player_left()
	if left_rt == null or left_rt.character_id != MangqiCornerCast.Id.JINJIN:
		_fail("左半應綁金金")
		return false
	# 金金無主動技。改測阿雞綁左半、右半回合不可用。
	var aji_ids := [
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.LETIAN,
		MangqiCornerCast.Id.LONGGE,
	]
	if not session.set_four_cast(aji_ids):
		_fail("阿雞左半配置失敗")
		return false
	session.rules.phase = MangqiFourMatchRules.Phase.PLAYER_RIGHT
	var gate := session.skill_gate(session.runtime_player_left())
	if gate == "":
		_fail("右半回合不應允許左半技能")
		return false
	var peek: Dictionary = session.try_active_peek()
	if bool(peek.get("ok", false)):
		_fail("右半回合窺車不應成功")
		return false
	session.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	if session.skill_gate(session.runtime_player_left()) != "":
		_fail("左半回合應可用左半阿雞")
		return false
	print("左半技能在右半回合不可用：%s" % gate)
	return true

func _test_color_label() -> bool:
	var session := MangqiFourMatchSession.new()
	session.start_match(MangqiFourMatchSession.AiLevel.EASY, MangqiFourMatchSession.Mode.PVAI)
	var before := session.color_status_text()
	var turn := session.turn_who_label()
	var status := action_status_of(session)
	if "紅" in before or "黑" in before or "紅" in turn or "黑" in turn or "紅" in status or "黑" in status:
		_fail("定色前出現顏色 before=%s turn=%s status=%s" % [before, turn, status])
		return false
	print("定色前畫面狀態：%s｜%s｜%s" % [before, turn, status])
	var flip: MangqiMove = null
	for x in [0, 1, 2, 3]:
		for y in MangqiBoard.HEIGHT:
			var piece: MangqiPiece = session.rules.board.get_piece(x, y)
			if piece != null and not piece.is_revealed and int(piece.color) == MangqiPiece.ColorSide.RED:
				flip = MangqiMove.new(x, y, x, y, true)
				break
		if flip != null:
			break
	if flip == null or not session.try_player_move(flip):
		_fail("找不到可翻的紅子")
		return false
	var after := session.color_status_text()
	if after != "你是紅棋":
		_fail("首翻紅之後應為你是紅棋，實際 %s" % after)
		return false
	var shown: MangqiPiece = session.rules.board.get_piece(flip.from_x, flip.from_y)
	print("首翻紅之後：%s（翻開 %s）" % [after, shown.display_name() if shown != null else "?"])
	return true

func action_status_of(session: MangqiFourMatchSession) -> String:
	# Same prompt the board uses. Loaded via the UI script's static.
	var ui = load("res://scripts/ui/four_main_ui.gd")
	return str(ui.action_status_text(session.rules))

func _test_chase_banner_and_loss() -> bool:
	# 新長捉啟用：橫幅「長捉警告（n/3）」；退回舊格不即警；三次判負「長捉落敗」
	if MangqiChaseDelay.CHASE_WARNINGS_PAUSED:
		_fail("CHASE_WARNINGS_PAUSED 應為 false")
		return false
	var banner := MangqiFourMatchSession.warning_banner_text(true, null, 1)
	if banner != "長捉警告（1/3）" or "追遲" in banner:
		_fail("橫幅應為長捉警告（1/3）：%s" % banner)
		return false
	var banner2 := MangqiFourMatchSession.warning_banner_text(true, null, 2)
	if banner2 != "長捉警告（2/3）":
		_fail("橫幅 2/3：%s" % banner2)
		return false
	print("長捉橫幅 n/3：OK")
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(9))
	rules.board.clear()
	# 黑卒 (1,2)。紅車 (1,0)→(1,1) 貼上；(1,1)→(1,0) 暫離；再回 (1,1) 踩舊格 — 不應即警
	rules.board.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(1, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	rules.board.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(3, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 8
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	if not rules.try_play_move(MangqiMove.new(1, 0, 1, 1)):
		_fail("長捉起手不合法")
		return false
	if not rules.try_play_move(MangqiMove.new(3, 3, 3, 2)):
		_fail("對手左半挪子失敗 phase=%s" % str(rules.phase))
		return false
	if not rules.try_play_move(MangqiMove.new(1, 1, 1, 0)):
		_fail("暫離失敗")
		return false
	if not rules.try_play_move(MangqiMove.new(3, 2, 3, 3)):
		_fail("對手第二手失敗 phase=%s" % str(rules.phase))
		return false
	if not rules.try_play_move(MangqiMove.new(1, 0, 1, 1)):
		_fail("走回舊格失敗")
		return false
	if rules.chase_delay.warning_count != 0:
		_fail("走回舊格不應即警，count=%d" % rules.chase_delay.warning_count)
		return false
	print("退回舊格不即警：OK")
	# 三次警告 → 長捉落敗
	rules.chase_delay.warning_count = 2
	rules._chase_offender = MangqiPiece.ColorSide.RED
	rules._settle_chase_warning(MangqiPiece.ColorSide.RED, false)
	if not rules.is_finished() or rules.get_outcome() != MangqiWinCondition.Outcome.BLACK_WIN:
		_fail("第三次應長捉判負 outcome=%d" % rules.get_outcome())
		return false
	if not rules.lost_by_chase:
		_fail("lost_by_chase 應為 true")
		return false
	var session := MangqiFourMatchSession.new()
	session.mode = MangqiFourMatchSession.Mode.PVAI
	session.rules = rules
	session.has_started = true
	if session.outcome_text() != "長捉落敗":
		_fail("outcome 應為長捉落敗 got %s" % session.outcome_text())
		return false
	print("長捉三次落敗：OK")
	return true

func _test_draw_third_ends() -> bool:
	var draw := MangqiDrawOffer.new()
	draw.non_capture_move_count = MangqiDrawOffer.NON_CAPTURE_THRESHOLD
	draw.condition_met_count = 1
	var t1 := MangqiFourMatchSession.warning_banner_text(false, draw)
	draw.condition_met_count = 2
	var t2 := MangqiFourMatchSession.warning_banner_text(false, draw)
	draw.condition_met_count = 3
	var t3 := MangqiFourMatchSession.warning_banner_text(false, draw)
	if t1 != "和局警告（1/3）" or t2 != "和局警告（2/3）" or t3 != "和局":
		_fail("和局警告字串 %s | %s | %s" % [t1, t2, t3])
		return false
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(12))
	rules.board.clear()
	rules.board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(6, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	rules.board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 4
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	rules.draw_offer.non_capture_move_count = MangqiDrawOffer.NON_CAPTURE_THRESHOLD - 1
	rules.draw_offer.condition_met_count = 2
	if not rules.try_play_move(MangqiMove.new(1, 1, 1, 0)):
		_fail("和局門檻那一步不合法")
		return false
	if not rules.is_finished() or rules.get_outcome() != MangqiWinCondition.Outcome.DRAW:
		_fail("和局第三次未結束 outcome=%s count=%d" % [str(rules.get_outcome()), rules.draw_offer.condition_met_count])
		return false
	print("和局警告：%s、%s；第三次：%s（對局結束）" % [t1, t2, t3])
	return true

func _test_elo_once() -> bool:
	# 2026-11-14：四人勝負不再計分，認輸也不寫回 Elo。
	var session := MangqiFourMatchSession.new()
	session.start_match(MangqiFourMatchSession.AiLevel.EASY, MangqiFourMatchSession.Mode.PVAI)
	session.configure_ratings(1000)
	session.resign_current()
	if not session.is_finished():
		_fail("認輸應對局結束")
		return false
	if session.elo_settled() or session.new_rating_player != null or session.rating_delta_player != null:
		_fail("四人結束不應再結算 Elo")
		return false
	print("FOUR_ELO_DISABLED_OK")
	return true

func _test_no_recross_other_may_cross() -> bool:
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(201))
	rules.board.clear()
	var a := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var b := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true)
	var blk := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true)
	rules.board.set_piece(3, 1, a)
	rules.board.set_piece(3, 2, b)
	rules.board.set_piece(6, 3, blk)
	_prep_colored(rules, MangqiFourMatchRules.Phase.PLAYER_LEFT)
	if not rules.half_cleared_for(MangqiPiece.ColorSide.RED, MangqiFourMatchRules.Half.LEFT):
		_fail("left should be clear before first cross")
		return false
	var cross_a := MangqiMove.new(3, 1, 4, 1)
	if not rules.is_legal(cross_a) or not rules.try_play_move(cross_a):
		_fail("first piece should cross when left is clear")
		return false
	if not rules.piece_has_crossed(a.id):
		_fail("crossed piece was not marked")
		return false
	if rules.piece_has_crossed(b.id):
		_fail("uncrossed teammate should not be marked")
		return false
	# Other uncrossed same-color piece may still cross (left still clear).
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	var cross_b := MangqiMove.new(3, 2, 4, 2)
	if not rules.is_legal(cross_b):
		_fail("second uncrossed piece should still be allowed to cross")
		return false
	# Isolate no-return: make right clear (move black to left) so only the new rule blocks 4↔3.
	rules.board.set_piece(6, 3, null)
	rules.board.set_piece(0, 0, blk)
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_RIGHT
	if not rules.half_cleared_for(MangqiPiece.ColorSide.RED, MangqiFourMatchRules.Half.RIGHT):
		_fail("right should be clear for the recross check")
		return false
	var back := MangqiMove.new(4, 1, 3, 1)
	if rules.is_legal(back) or rules.try_play_move(back):
		_fail("already-crossed piece must not step 4→3")
		return false
	for m in rules.get_legal_moves():
		if int(m.from_x) == 4 and int(m.from_y) == 1 and int(m.to_x) == 3:
			_fail("legal list still contains a recross")
			return false
	# Undo snapshot must restore crossed-id state.
	var snap: Dictionary = rules.capture_undo_snapshot()
	if a.id not in snap.get("crossed_ids", []):
		_fail("undo snapshot missing crossed id")
		return false
	var later := MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true)
	rules.board.set_piece(5, 0, later)
	rules.mark_piece_crossed(later.id)
	rules.restore_undo_snapshot(snap)
	if not rules.piece_has_crossed(a.id):
		_fail("restore lost crossed id")
		return false
	if rules.piece_has_crossed(later.id):
		_fail("restore did not drop later crossed id")
		return false
	print("FOUR_NO_RECROSS_OK")
	return true

func _make_duo_session(seats: Array) -> MangqiFourMatchSession:
	var s := MangqiFourMatchSession.new()
	s.empty_seats_are_ai = true
	s.configure_seats(seats)
	s.set_four_cast([
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.LETIAN,
		MangqiCornerCast.Id.LONGGE,
	])
	s.start_match(MangqiFourMatchSession.AiLevel.MID, s.mode)
	return s

func _layout_cross_ready(rules: MangqiFourMatchRules, extra_right_red: bool) -> MangqiPiece:
	rules.board.clear()
	var a := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var blk := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true)
	rules.board.set_piece(3, 1, a)
	rules.board.set_piece(6, 3, blk)
	if extra_right_red:
		var r2 := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true)
		rules.board.set_piece(5, 0, r2)
	_prep_colored(rules, MangqiFourMatchRules.Phase.PLAYER_LEFT)
	return a

func _test_coop_reinforce_no_takeover() -> bool:
	var s := _make_duo_session(["玩家一", "", "玩家二", ""])
	if s.mode != MangqiFourMatchSession.Mode.PVAI:
		_fail("合作應為 PVAI，得 %s" % str(s.mode))
		return false
	var a: MangqiPiece = _layout_cross_ready(s.rules, false)
	if s._seat_has_human_controller(1) or s._seat_has_human_controller(3):
		_fail("合作空席（對手電腦）不應被接管")
		return false
	if not s._seat_has_human_controller(2) or s._controller_username_for_seat(2) != "玩家二":
		_fail("合作右半本應由玩家二負責")
		return false
	if not s.is_human_to_move():
		_fail("合作開局 PLAYER_LEFT 應由玩家一走")
		return false
	if not s.try_player_move(MangqiMove.new(3, 1, 4, 1)):
		_fail("合作玩家一過河失敗")
		return false
	if not s.rules.piece_has_crossed(a.id):
		_fail("合作過河未記 piece.id")
		return false
	# Do not take over the far half: still 玩家二, never 玩家一.
	if s._controller_username_for_seat(2) != "玩家二":
		_fail("合作過河後右半仍應由玩家二走，得到 %s" % s._controller_username_for_seat(2))
		return false
	if s._controller_username_for_seat(0) != "玩家一":
		_fail("合作玩家一仍管左半")
		return false
	# Next player-right phase should let P2 move the reinforced piece.
	if s.rules.phase != MangqiFourMatchRules.Phase.PLAYER_RIGHT:
		# Left is empty of actions (no hidden, no red); opp-left has no black on left → passes expected.
		s.rules.resolve_passes()
	if s.rules.phase != MangqiFourMatchRules.Phase.PLAYER_RIGHT:
		_fail("過河後應輪到 PLAYER_RIGHT（玩家二），phase=%d pass=%d" % [s.rules.phase, s.rules.last_pass_count])
		return false
	if not s.is_human_to_move():
		_fail("PLAYER_RIGHT 應由玩家二走增援棋")
		return false
	if s._controller_username_for_seat(int(s.rules.phase) % 4) != "玩家二":
		_fail("當前相位控制者應為玩家二")
		return false
	var step := MangqiMove.new(4, 1, 4, 0)
	if not s.rules.is_legal(step) or not s.try_player_move(step):
		_fail("玩家二應可走已過河到右半的棋")
		return false
	# Left has no player pieces: PLAYER_LEFT must be skipped.
	s.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	var n: int = s.rules.resolve_passes()
	if n <= 0 or s.rules.phase == MangqiFourMatchRules.Phase.PLAYER_LEFT:
		_fail("左半無棋可走時應跳過 PLAYER_LEFT")
		return false
	print("FOUR_COOP_REINFORCE_OK")
	return true

func _test_versus_takeover_after_cross() -> bool:
	var s := _make_duo_session(["玩家一", "", "", "玩家二"])
	if s.mode != MangqiFourMatchSession.Mode.PVP:
		_fail("對陣因席 3 有人應為混合 PVP，得 %s" % str(s.mode))
		return false
	var a: MangqiPiece = _layout_cross_ready(s.rules, true)
	# Before P1 crosses, seat 2 (PR, same-color AI) is still AI.
	if s._seat_has_human_controller(2):
		_fail("對陣未過河前席 2 不應被接管")
		return false
	if s._controller_username_for_seat(2) != "":
		_fail("未過河前席 2 控制者應為空（AI）")
		return false
	s.rules.phase = MangqiFourMatchRules.Phase.PLAYER_RIGHT
	if s.is_human_to_move() or not s.needs_ai_move():
		_fail("未過河前 PLAYER_RIGHT 應由 AI 走")
		return false
	# AI teammate crossing first must not grant takeover.
	s.rules.phase = MangqiFourMatchRules.Phase.PLAYER_RIGHT
	var ai_cross_ready := MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true)
	s.rules.board.set_piece(4, 3, ai_cross_ready)
	# Right not cleared (black at 6,3), so AI cannot actually cross; that's fine.
	# Instead simulate an AI-phase river move only if legal — skip if blocked.
	# Mark would only happen via try_play_move on that phase, which is AI (not human).
	# Use a dedicated board: temporarily clear right and try request_ai_move? Too heavy.
	# Direct: append a fake log entry for seat 2 crossing and ensure takeover stays off
	# because it is not the named human's own phase. Then clear the log.
	s._ply_log.append({
		"half": MangqiFourMatchRules.Half.RIGHT,
		"seat": "player",
		"move": MangqiMove.new(4, 3, 3, 3),
		"is_flip": false,
	})
	if s._seat_has_human_controller(2):
		_fail("AI 隊友自己先過河不應讓玩家接管")
		return false
	s._ply_log.clear()
	s.rules.board.set_piece(4, 3, null)
	# Now P1 crosses on their own phase.
	s.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	if not s.is_human_to_move():
		_fail("PLAYER_LEFT 應由玩家一走")
		return false
	if not s.try_player_move(MangqiMove.new(3, 1, 4, 1)):
		_fail("對陣玩家一過河失敗")
		return false
	if not s.rules.piece_has_crossed(a.id):
		_fail("對陣過河未記 piece.id")
		return false
	if not s._seat_has_human_controller(2):
		_fail("玩家一過河後應接管席 2")
		return false
	if s._controller_username_for_seat(2) != "玩家一":
		_fail("席 2 控制者應為玩家一，得 %s" % s._controller_username_for_seat(2))
		return false
	if s.rules.phase != MangqiFourMatchRules.Phase.PLAYER_RIGHT:
		s.rules.resolve_passes()
	if s.rules.phase != MangqiFourMatchRules.Phase.PLAYER_RIGHT:
		_fail("過河後應到 PLAYER_RIGHT，phase=%d" % s.rules.phase)
		return false
	if not s.is_human_to_move() or s.needs_ai_move():
		_fail("過河後 PLAYER_RIGHT 應由人類走，不再是 AI")
		return false
	# Human can move the former-AI same-color piece already on the right.
	var r2: MangqiPiece = s.rules.board.get_piece(5, 0)
	if r2 == null:
		_fail("missing original right-half red")
		return false
	var mv_ai_piece := MangqiMove.new(5, 0, 5, 1)
	if not s.rules.is_legal(mv_ai_piece) or not s.try_player_move(mv_ai_piece):
		_fail("過河後人類應可走右半原 AI 同色棋")
		return false
	# Undo the last ply (and if needed the cross): takeover follows the ply log.
	# Restore to the pre-cross snapshot stored on the first remaining human cross.
	var cross_i := -1
	for i in s._ply_log.size():
		var e: Dictionary = s._ply_log[i]
		if MangqiFourMatchSession._move_is_river_cross(e.get("move")):
			cross_i = i
			break
	if cross_i < 0:
		_fail("ply log missing the river cross")
		return false
	var snap: Dictionary = s._ply_log[cross_i]["snap"]
	s.rules.restore_undo_snapshot(snap)
	s._ply_log = s._ply_log.slice(0, cross_i)
	if s._seat_has_human_controller(2):
		_fail("undo 過河後席 2 應回到 AI")
		return false
	if s.rules.piece_has_crossed(a.id):
		_fail("undo 應清掉已過河標記")
		return false
	# Official default: empty_seats_are_ai=false still co-controls without crossing.
	var official := MangqiFourMatchSession.new()
	if official.empty_seats_are_ai:
		_fail("empty_seats_are_ai 預設必須是 false")
		return false
	official.configure_seats(["玩家一", "", "", ""])
	if not official._seat_has_human_controller(2):
		_fail("官方主選單共控：空的隊友席仍應由人類代管")
		return false
	print("FOUR_VERSUS_TAKEOVER_OK")
	return true

func _test_four_both_zero_not_draw() -> bool:
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(301))
	rules.board.clear()
	_prep_colored(rules, MangqiFourMatchRules.Phase.PLAYER_LEFT)
	if rules.board.count_pieces(MangqiPiece.ColorSide.RED) != 0 or rules.board.count_pieces(MangqiPiece.ColorSide.BLACK) != 0:
		_fail("setup should be empty")
		return false
	var ev: int = MangqiWinCondition.evaluate(rules.board)
	if ev != MangqiWinCondition.Outcome.DRAW:
		_fail("經典 evaluate 在雙方 0 仍應是 DRAW（未改 win_condition.gd）")
		return false
	var out: int = rules.get_outcome()
	if out == MangqiWinCondition.Outcome.DRAW:
		_fail("四人雙方棋數為 0 時 get_outcome 不應是 DRAW")
		return false
	if out != MangqiWinCondition.Outcome.NONE:
		_fail("四人雙方 0 預期 NONE，得 %d" % out)
		return false
	# One side wiped still wins.
	var red := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	rules.board.set_piece(1, 1, red)
	if rules.get_outcome() != MangqiWinCondition.Outcome.RED_WIN:
		_fail("一方吃光且另一方仍有棋應判該方勝")
		return false
	print("FOUR_BOTH_ZERO_NOT_DRAW_OK")
	return true

func _test_solo_school_cast_kept() -> bool:
	# School solo four: seats all empty, empty_seats_are_ai=false, humans are 0 and 2.
	# Player's selected CornerCast must survive _reroll_ai_cast_corners.
	var ui_script: Script = load("res://scripts/ui/four_main_ui.gd")
	var ui = ui_script.new()
	ui.empty_seats_are_ai = false
	ui.seat_usernames = ["", "", "", ""]
	# Mimic _school_flow_four_cast(AJI, -1, -1) → [AJI, then remaining ids].
	var picked: int = MangqiCornerCast.Id.AJI
	var ids: Array = [picked]
	for i in 4:
		if i not in ids:
			ids.append(i)
		if ids.size() == 4:
			break
	ui._cast_ids = ids.duplicate()
	if not ui._seat_is_ai_for_cast(1) or not ui._seat_is_ai_for_cast(3):
		_fail("solo empty names: seats 1/3 should be AI for cast")
		return false
	if ui._seat_is_ai_for_cast(0) or ui._seat_is_ai_for_cast(2):
		_fail("solo empty names: seats 0/2 must stay human so the pick is not rerolled")
		return false
	ui._reroll_ai_cast_corners()
	if int(ui._cast_ids[0]) != picked:
		_fail("solo 選角丟失：席 0 應保留阿雞，得 %s" % MangqiCornerCast.display_name(int(ui._cast_ids[0])))
		return false
	if not MangqiCornerCast.is_valid_id(int(ui._cast_ids[2])):
		_fail("人類席 2 應有不重複角色")
		return false
	if int(ui._cast_ids[2]) == picked:
		_fail("席 2 角色不可與席 0 重複")
		return false
	var seen := {}
	for i in 4:
		var cid := int(ui._cast_ids[i])
		if cid in seen or not MangqiCornerCast.is_valid_id(cid):
			_fail("四人角色必須四個不重複有效 id")
			return false
		seen[cid] = true
	# Duo coop / versus must still keep named-seat casts.
	ui.empty_seats_are_ai = true
	ui.seat_usernames = ["玩家一", "", "玩家二", ""]
	ui._cast_ids = [
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.LETIAN,
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.LONGGE,
	]
	ui._reroll_ai_cast_corners()
	if int(ui._cast_ids[0]) != MangqiCornerCast.Id.JINJIN or int(ui._cast_ids[2]) != MangqiCornerCast.Id.AJI:
		_fail("雙人合作選角被 reroll 改掉")
		return false
	ui.seat_usernames = ["玩家一", "", "", "玩家二"]
	ui._cast_ids = [
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.LETIAN,
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.LONGGE,
	]
	ui._reroll_ai_cast_corners()
	if int(ui._cast_ids[0]) != MangqiCornerCast.Id.JINJIN or int(ui._cast_ids[3]) != MangqiCornerCast.Id.LONGGE:
		_fail("雙人對戰選角被 reroll 改掉")
		return false
	ui.free()
	print("FOUR_SOLO_SCHOOL_CAST_KEPT_OK")
	return true

