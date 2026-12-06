## Hidden AI (~Elo 1450): very strong; perfect info of all face-down pieces.
## Unlock: player rating ≥ 1500 (see MangqiMatchSession.HIDDEN_UNLOCK_RATING).
class_name MangqiHiddenAi
extends RefCounted

var _rng: RandomNumberGenerator

func _init(rng: RandomNumberGenerator = null) -> void:
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()

func choose_move(board: MangqiBoard, side: MangqiPiece.ColorSide) -> MangqiMove:
	var legal: Array = MangqiAiEval.legal_moves(board, side)
	if legal.is_empty():
		push_error("Hidden AI: no legal moves")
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

	# Perfect-info flip: know exact piece under the disc.
	if move.is_flip:
		var hidden: MangqiPiece = board.get_piece(move.from_x, move.from_y)
		var flip_score: int = 50 + dark * 2
		if hidden != null:
			if hidden.color == side:
				# Revealing own: modest info; avoid if it would hang immediately after.
				flip_score += MangqiAiEval.material_value(hidden.type) / 30
				var sim_f: MangqiBoard = MangqiAiEval.simulate_move(board, move, side)
				if MangqiAiEval.is_under_attack(sim_f, move.from_x, move.from_y, side):
					flip_score -= MangqiAiEval.material_value(hidden.type) / 2 + 100
				else:
					flip_score += 25
			else:
				# Revealing enemy: strong — sets up capture next; value by rank.
				flip_score += 90 + MangqiAiEval.material_value(hidden.type) / 8
				# Extra if we already have an adjacent capturer ready.
				if _has_adjacent_capturer(board, move.from_x, move.from_y, side, hidden):
					flip_score += 180
		flip_score += MangqiAiEval.evaluate_perfect(board, side) / 100
		return flip_score

	var sim: MangqiBoard = board.clone()
	var applied := MangqiMove.new(move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture)
	var target: MangqiPiece = sim.get_piece(applied.to_x, applied.to_y)
	if target != null and target.is_revealed and target.color != side:
		applied.is_capture = true
	var capture_bonus: int = 0
	if applied.is_capture and target != null:
		capture_bonus = MangqiAiEval.material_value(target.type)
		if target.type == MangqiPiece.Type.GENERAL:
			capture_bonus += 5000
	sim.apply_move(applied)

	if sim.count_pieces(opp) == 0:
		return 250000 + capture_bonus
	if sim.count_pieces(side) == 0:
		return -250000

	var score: int = MangqiAiEval.evaluate_perfect(sim, side) + capture_bonus

	var hanging_land: bool = MangqiAiEval.is_under_attack(sim, applied.to_x, applied.to_y, side)
	if hanging_land:
		var landed: MangqiPiece = sim.get_piece(applied.to_x, applied.to_y)
		if landed != null:
			var land_v: int = MangqiAiEval.material_value(landed.type)
			var net: int = capture_bonus - land_v
			if net <= 0:
				score -= land_v + 120
			else:
				score -= land_v / 4

	var hang_after: int = MangqiAiEval.hanging_own_value(sim, side)
	if hang_after < hang_before:
		score += (hang_before - hang_after) / 2 + 60
	if gen_threat and not MangqiAiEval.own_general_threatened(sim, side):
		score += 4000
	elif not gen_threat and MangqiAiEval.own_general_threatened(sim, side):
		score -= 5000

	# Deeper reply: opponent best capture + one quiet threat via perfect eval delta.
	var worst_reply: int = MangqiAiEval.best_opponent_capture_gain(sim, opp)
	score -= worst_reply

	# 2-ply perfect: sample opponent's best reply score (captures + a few quiets).
	var opp_moves: Array = MangqiAiEval.legal_moves(sim, opp)
	var worst_eval: int = 2147483647
	var checked: int = 0
	for om in opp_moves:
		if om.is_flip:
			# Hidden knows flip outcome for opp too — treat as real threat/info.
			var hs: int = _quick_opp_flip_threat(sim, om, opp, side)
			if hs < worst_eval:
				worst_eval = hs
			checked += 1
			continue
		var og: int = MangqiAiEval.capture_gain(sim, om)
		if og <= 0 and not om.is_capture and checked > 12:
			continue
		var sim2: MangqiBoard = MangqiAiEval.simulate_move(sim, om, opp)
		var ev: int = MangqiAiEval.evaluate_perfect(sim2, side)
		if ev < worst_eval:
			worst_eval = ev
		checked += 1
		if checked >= 28:
			break
	if worst_eval < 2147483647:
		score += (worst_eval - MangqiAiEval.evaluate_perfect(sim, side)) / 2

	# Prefer not hanging own general move.
	var moved: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if moved != null and moved.type == MangqiPiece.Type.GENERAL and hanging_land:
		score -= 3000

	return score

func _has_adjacent_capturer(board: MangqiBoard, x: int, y: int, side: MangqiPiece.ColorSide, enemy: MangqiPiece) -> bool:
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for d in 4:
		var ax: int = x + dx[d]
		var ay: int = y + dy[d]
		var atk: MangqiPiece = board.get_piece(ax, ay)
		if atk == null or not atk.is_on_board or not atk.is_revealed:
			continue
		if atk.color != side:
			continue
		# Pretend enemy is revealed for can_capture check.
		var probe := MangqiPiece.new(enemy.type, enemy.color, true)
		if MangqiCaptureRules.can_capture(atk, probe):
			return true
	return false

func _quick_opp_flip_threat(board: MangqiBoard, flip: MangqiMove, opp: MangqiPiece.ColorSide, side: MangqiPiece.ColorSide) -> int:
	var sim: MangqiBoard = MangqiAiEval.simulate_move(board, flip, opp)
	return MangqiAiEval.evaluate_perfect(sim, side)

func _pick(list: Array) -> MangqiMove:
	return list[_rng.randi_range(0, list.size() - 1)]
