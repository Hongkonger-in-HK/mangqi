## Hard AI (~Elo 1200): 1-ply + light 2-ply; preserve/layout first, then captures.
class_name MangqiHardAi
extends RefCounted

var _rng: RandomNumberGenerator

func _init(rng: RandomNumberGenerator = null) -> void:
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()

func choose_move(board: MangqiBoard, side: MangqiPiece.ColorSide) -> MangqiMove:
	var legal: Array = MangqiAiEval.legal_moves(board, side)
	if legal.is_empty():
		push_error("Hard AI: no legal moves")
		return null
	legal = MangqiAiEval.filter_sacrifice_moves(board, side, legal)
	var forced: Array = MangqiAiEval.priority_captures(board, side, legal)
	if not forced.is_empty():
		legal = forced
	var dark: int = MangqiAiEval.count_dark(board)
	var best_score: int = -2147483648
	var best: Array = []
	for m in legal:
		var score: int = _score_move(board, m, side, dark)
		if score > best_score:
			best_score = score
			best.clear()
			best.append(m)
		elif score == best_score:
			best.append(m)
	return _pick(best)

func _score_move(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide, dark: int) -> int:
	var opp: MangqiPiece.ColorSide = (
		MangqiPiece.ColorSide.BLACK
		if side == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)
	var hang_before: int = MangqiAiEval.hanging_own_value(board, side)
	var gen_threat: bool = MangqiAiEval.own_general_threatened(board, side)

	if move.is_flip:
		var flip_score: int = 55 + dark * 4
		if dark >= 20:
			flip_score += 70
		elif dark >= 12:
			flip_score += 35
		elif dark >= 6:
			flip_score += 15
		# Prefer flip for info; still deprioritize when own pieces hang badly.
		if hang_before > 0:
			flip_score -= 25
		if gen_threat:
			flip_score -= 40
		return flip_score + MangqiAiEval.evaluate(board, side) / 80

	var sim: MangqiBoard = board.clone()
	var applied := MangqiMove.new(move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture)
	var target: MangqiPiece = sim.get_piece(applied.to_x, applied.to_y)
	if target != null and target.is_revealed and target.color != side:
		applied.is_capture = true
	var capture_bonus: int = 0
	var mover_v: int = MangqiAiEval.mover_value(board, move)
	if applied.is_capture and target != null:
		capture_bonus = MangqiAiEval.material_value(target.type)
		# 將 valued as material (wipe-all is the true win). Soft, not auto-force.
		if target.type == MangqiPiece.Type.GENERAL:
			capture_bonus += 4000
	sim.apply_move(applied)

	if sim.count_pieces(opp) == 0:
		return 200000 + capture_bonus
	if sim.count_pieces(side) == 0:
		return -200000

	# Soft-count capture: preserve/layout outweigh raw material grabs.
	var score: int = MangqiAiEval.evaluate(sim, side) + capture_bonus / 2

	# Strong avoid free captures (landing square under attack).
	var hanging_land: bool = MangqiAiEval.is_under_attack(sim, applied.to_x, applied.to_y, side)
	if hanging_land:
		var landed: MangqiPiece = sim.get_piece(applied.to_x, applied.to_y)
		if landed != null:
			var land_v: int = MangqiAiEval.material_value(landed.type)
			var net: int = capture_bonus - land_v
			if net <= 0:
				score -= land_v + 160  # suicidal / even — heavier than before
			else:
				score -= land_v / 2  # winning but still risky

	# Defense / king safety bonuses (prefer保子 over吃).
	var hang_after: int = MangqiAiEval.hanging_own_value(sim, side)
	if hang_after < hang_before:
		score += (hang_before - hang_after) + 80
	elif hang_after > hang_before:
		score -= (hang_after - hang_before) + 40
	if gen_threat and not MangqiAiEval.own_general_threatened(sim, side):
		score += 3200
	elif not gen_threat and MangqiAiEval.own_general_threatened(sim, side):
		score -= 4500

	# Light 2-ply: opponent best capture reply (incl. hanging our landed piece).
	var worst_reply: int = MangqiAiEval.best_opponent_capture_gain(sim, opp)
	score -= int(worst_reply * 1.25)

	# Prefer info / layout while many dark remain — dampen quiet non-captures less,
	# but dampen low-value captures that leave pieces hanging.
	if dark >= 16 and capture_bonus == 0 and not hanging_land:
		score += 10  # slight bias to exploring / positioning over nothing
	if dark >= 12 and capture_bonus > 0 and capture_bonus < MangqiAiEval.material_value(MangqiPiece.Type.HORSE) and hanging_land:
		score -= 60

	# Prefer not moving general into danger needlessly.
	var moved: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if moved != null and moved.type == MangqiPiece.Type.GENERAL and hanging_land:
		score -= 2500

	# Mild preference for safer trades only.
	if capture_bonus > 0 and not hanging_land:
		score += mini(capture_bonus, mover_v) / 80
	return score

func _pick(list: Array) -> MangqiMove:
	return list[_rng.randi_range(0, list.size() - 1)]
