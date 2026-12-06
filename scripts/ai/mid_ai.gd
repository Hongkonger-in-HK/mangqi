## Mid AI (~Elo 1600, UI: Grok): preserve / layout first; only take clearly good captures.
## 2026-11-01: LeadPress／雙優勢圍獵已取消（見 AI_PATCH_CANCEL_LEAD_PRESS_HUNT_20261101.md）。
class_name MangqiMidAi
extends RefCounted

var _rng: RandomNumberGenerator
## Session half-moves (RR／smoke／self-increment).
var moves_made: int = 0

func _init(rng: RandomNumberGenerator = null) -> void:
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()

var _sac_board: MangqiBoard = null
var _sac_side: int = 0
var _sac_legal: Array = []

func choose_move(board: MangqiBoard, side: MangqiPiece.ColorSide) -> MangqiMove:
	var legal: Array = MangqiAiEval.legal_moves(board, side)
	if legal.is_empty():
		push_error("Mid AI: no legal moves")
		return null
	legal = MangqiAiEval.filter_sacrifice_moves(board, side, legal)
	_sac_board = board
	_sac_side = side
	_sac_legal = legal
	var forced: Array = MangqiAiEval.priority_captures(board, side, legal)
	if not forced.is_empty():
		legal = forced

	var opp: MangqiPiece.ColorSide = (
		MangqiPiece.ColorSide.BLACK
		if side == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)
	var dark: int = MangqiAiEval.count_dark(board)
	var hang_before: int = MangqiAiEval.hanging_own_value(board, side)
	var gen_threat: bool = MangqiAiEval.own_general_threatened(board, side)

	# Wipe-all is true terminal — take immediately.
	var wipe: Array = []
	for m in legal:
		if m.is_flip:
			continue
		var sim: MangqiBoard = MangqiAiEval.simulate_move(board, m, side)
		if sim.count_pieces(opp) == 0:
			wipe.append(m)
	if wipe.size() > 0:
		return _done(_pick(wipe))

	var best_cap_score: int = -2147483648
	var best_caps: Array = []
	var safe_caps: Array = []
	var defense: Array = []
	var safe_quiet: Array = []
	var flips: Array = []
	var unsafe_moves: Array = []

	for m in legal:
		if m.is_flip:
			flips.append(m)
			continue
		var gain: int = MangqiAiEval.capture_gain(board, m)
		var net: int = MangqiAiEval.net_trade(board, m, side)
		var free: bool = MangqiAiEval.gives_free_capture(board, m, side)
		var sim2: MangqiBoard = MangqiAiEval.simulate_move(board, m, side)
		var hang_after: int = MangqiAiEval.hanging_own_value(sim2, side)
		var gen_ok: bool = not MangqiAiEval.own_general_threatened(sim2, side)

		if gain > 0 or m.is_capture:
			var cap_score: int = net
			if MangqiAiEval.is_general_capture(board, m):
				cap_score += 600
			# Require clearly positive net and not hanging, or large winning trade.
			if free and net <= MangqiAiEval.material_value(MangqiPiece.Type.SOLDIER):
				unsafe_moves.append(m)
			elif net <= 0 and not MangqiAiEval.is_general_capture(board, m):
				unsafe_moves.append(m)
			else:
				if not free and net > 0:
					safe_caps.append(m)
				if cap_score > best_cap_score:
					best_cap_score = cap_score
					best_caps.clear()
					best_caps.append(m)
				elif cap_score == best_cap_score:
					best_caps.append(m)
			continue

		if hang_after < hang_before or (gen_threat and gen_ok):
			if not free:
				defense.append(m)
			elif hang_after + MangqiAiEval.mover_value(board, m) / 2 < hang_before:
				defense.append(m)
			else:
				unsafe_moves.append(m)
			continue

		if not free:
			safe_quiet.append(m)
		else:
			unsafe_moves.append(m)

	# Preserve hanging pieces / king before low-value eats.
	if defense.size() > 0 and (hang_before > 0 or gen_threat):
		return _done(_pick(defense))

	# Safe clearly-positive captures.
	if safe_caps.size() > 0 and best_cap_score > 0:
		var safe_best: Array = []
		for m2 in best_caps:
			if m2 in safe_caps:
				safe_best.append(m2)
		if safe_best.size() > 0:
			return _done(_pick(safe_best))
		return _done(_pick(safe_caps))

	# Strong winning trade even if landing hangs (net >> 0).
	if best_caps.size() > 0 and best_cap_score >= MangqiAiEval.material_value(MangqiPiece.Type.HORSE):
		return _done(_pick(best_caps))

	if defense.size() > 0:
		return _done(_pick(defense))

	# Layout / info flips preferred over quiet greed.
	if flips.size() > 0:
		if dark >= 20:
			return _done(_pick(flips))
		if dark >= 12 and _rng.randf() < 0.60:
			return _done(_pick(flips))
		if dark >= 6 and safe_quiet.is_empty():
			return _done(_pick(flips))

	if safe_quiet.size() > 0:
		return _done(_pick(safe_quiet))
	if flips.size() > 0:
		return _done(_pick(flips))
	if best_caps.size() > 0 and best_cap_score > 0:
		return _done(_pick(best_caps))
	if unsafe_moves.size() > 0:
		var least: int = -2147483648
		var pool: Array = []
		for um in unsafe_moves:
			var n2: int = MangqiAiEval.net_trade(board, um, side)
			if n2 > least:
				least = n2
				pool.clear()
				pool.append(um)
			elif n2 == least:
				pool.append(um)
		return _done(_pick(pool if pool.size() > 0 else unsafe_moves))
	return _done(_pick(legal))

func _done(move: MangqiMove) -> MangqiMove:
	moves_made += 1
	return MangqiAiEval.apply_sacrifice_gate(_sac_board, _sac_side, _sac_legal, move)

func _pick(list: Array) -> MangqiMove:
	return list[_rng.randi_range(0, list.size() - 1)]
