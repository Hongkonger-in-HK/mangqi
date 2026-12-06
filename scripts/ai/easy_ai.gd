## Easy AI (~Elo 1400, RR V2 / UI GPT): preserve pieces first; flips / quiet layout before greedy eats.
class_name MangqiEasyAi
extends RefCounted

## Miss rate for "good" captures that are still hanging or low-net.
const MISS_RISKY_CAPTURE_RATE: float = 0.45
var _rng: RandomNumberGenerator

func _init(rng: RandomNumberGenerator = null) -> void:
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()

func choose_move(board: MangqiBoard, side: MangqiPiece.ColorSide) -> MangqiMove:
	var legal: Array = MangqiAiEval.legal_moves(board, side)
	if legal.is_empty():
		push_error("Easy AI: no legal moves")
		return null
	legal = MangqiAiEval.filter_sacrifice_moves(board, side, legal)
	var forced: Array = MangqiAiEval.priority_captures(board, side, legal)
	if not forced.is_empty():
		legal = forced

	var hang_before: int = MangqiAiEval.hanging_own_value(board, side)
	var gen_threat: bool = MangqiAiEval.own_general_threatened(board, side)
	var dark: int = MangqiAiEval.count_dark(board)

	var flips: Array = []
	var safe_caps: Array = []
	var risky_caps: Array = []
	var defense: Array = []
	var safe_quiet: Array = []
	var unsafe: Array = []

	for m in legal:
		if m.is_flip:
			flips.append(m)
			continue
		var free: bool = MangqiAiEval.gives_free_capture(board, m, side)
		var net: int = MangqiAiEval.net_trade(board, m, side)
		var gain: int = MangqiAiEval.capture_gain(board, m)
		var sim: MangqiBoard = MangqiAiEval.simulate_move(board, m, side)
		var hang_after: int = MangqiAiEval.hanging_own_value(sim, side)
		var gen_ok: bool = not MangqiAiEval.own_general_threatened(sim, side)

		if gain > 0 or m.is_capture:
			# Only keep clearly safe net-positive eats; hang/even trades go to risky.
			if not free and net > 0:
				safe_caps.append(m)
			elif MangqiAiEval.is_general_capture(board, m) and net >= 0:
				safe_caps.append(m)
			else:
				risky_caps.append(m)
			continue

		if hang_after < hang_before or (gen_threat and gen_ok):
			if not free:
				defense.append(m)
			else:
				unsafe.append(m)
			continue
		if not free:
			safe_quiet.append(m)
		else:
			unsafe.append(m)

	# 1) Save hanging pieces / king before eating.
	if defense.size() > 0 and (hang_before > 0 or gen_threat):
		return _pick(defense)

	# 2) Early flips for info / layout (not always, but often).
	if dark >= 22 and flips.size() > 0 and _rng.randf() < 0.80:
		return _pick(flips)
	if dark >= 14 and flips.size() > 0 and _rng.randf() < 0.50:
		return _pick(flips)

	# 3) Safe net-positive captures only.
	if safe_caps.size() > 0:
		return _pick(safe_caps)

	# 4) Quiet safe moves preferred over risky eats.
	if safe_quiet.size() > 0 and _rng.randf() < 0.70:
		return _pick(safe_quiet)
	if flips.size() > 0 and _rng.randf() < 0.45:
		return _pick(flips)

	# 5) Risky captures often skipped.
	if risky_caps.size() > 0 and _rng.randf() >= MISS_RISKY_CAPTURE_RATE:
		return _pick(risky_caps)

	if defense.size() > 0:
		return _pick(defense)
	if safe_quiet.size() > 0:
		return _pick(safe_quiet)
	if flips.size() > 0:
		return _pick(flips)
	if risky_caps.size() > 0:
		return _pick(risky_caps)
	if unsafe.size() > 0:
		return _pick(unsafe)
	return _pick(legal)

func _pick(list: Array) -> MangqiMove:
	return list[_rng.randi_range(0, list.size() - 1)]
