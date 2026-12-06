## 冚棋高難度（學校「高」／HARD）：Grok 研究編成的 2–3 層搜索引擎。
## 與中（Gemini 1 層啟發式）不同構：將死 1–2 步、開局資訊帳、過河仕相殺網、長將／長捉迴避。
class_name MangqiKamAiHigh
extends RefCounted

const MATE := 90000
const DEPTH := 3
const TIME_BUDGET_MSEC := 550
const BRANCH_CAP := 12
const ROOT_BRANCH := 16

var _rng: RandomNumberGenerator
var _viewer: int = 0
var _deadline: int = 0
var _timed_out: bool = false


func choose_move(rules: MangqiKamRules, rng: RandomNumberGenerator) -> MangqiKamMove:
	if rules == null:
		return null
	_rng = rng
	_viewer = rules.side_to_move
	_timed_out = false
	_deadline = Time.get_ticks_msec() + TIME_BUDGET_MSEC
	var moves: Array = rules.get_legal_moves()
	if moves.is_empty():
		return null
	var S := MangqiKamAiSupport
	moves = S.filter_sacrifice(rules, moves, _viewer)
	if moves.is_empty():
		return null
	# Mate / stalemate in 1.
	var mates: Array = []
	for m0 in moves:
		var m: MangqiKamMove = m0
		if S.is_immediate_win(rules, m, _viewer):
			mates.append(m)
	if not mates.is_empty():
		return mates[rng.randi_range(0, mates.size() - 1)]
	moves = S.filter_perpetual(rules, moves, _viewer)
	# Mate in 2 (high only), only on checking moves so the budget is left for 2-ply search.
	var mate2: MangqiKamMove = _find_mate_in_two(rules, moves)
	if mate2 != null:
		return mate2
	var ordered: Array = _order_moves(rules, moves)
	# Always finish a depth-2 pass over the root list (this is what beats shallow mid tactics).
	# Depth 3 only uses leftover time and must not wipe a completed depth-2 result mid-loop.
	var best: Array = []
	var best_sc := -9999999
	var cap2: int = mini(maxi(ordered.size(), 1), ROOT_BRANCH)
	for i in cap2:
		var mv: MangqiKamMove = ordered[i]
		var u = S.apply_honest(rules, mv, _viewer)
		var sc: int
		if rules.get_legal_moves(rules.side_to_move).is_empty():
			sc = MATE - 1
		else:
			sc = -_negamax(rules, 1, -9999999, 9999999, 1)
		S.undo_honest(rules, u)
		sc += _root_opening_adjust(rules, mv)
		if sc > best_sc:
			best_sc = sc
			best = [mv]
		elif sc == best_sc:
			best.append(mv)
	# Optional depth-3 refinement if time remains.
	if Time.get_ticks_msec() + 120 < _deadline and not _timed_out:
		var best3: Array = []
		var best3_sc := -9999999
		var cap3: int = mini(BRANCH_CAP, ordered.size())
		var unfinished := false
		for i in cap3:
			if Time.get_ticks_msec() >= _deadline:
				_timed_out = true
				unfinished = true
				break
			var mv3: MangqiKamMove = ordered[i]
			var u3 = S.apply_honest(rules, mv3, _viewer)
			var sc3: int
			if rules.get_legal_moves(rules.side_to_move).is_empty():
				sc3 = MATE - 1
			else:
				sc3 = -_negamax(rules, 2, -9999999, 9999999, 1)
			S.undo_honest(rules, u3)
			sc3 += _root_opening_adjust(rules, mv3)
			if sc3 > best3_sc:
				best3_sc = sc3
				best3 = [mv3]
			elif sc3 == best3_sc:
				best3.append(mv3)
		if not unfinished and not best3.is_empty():
			best = best3
			best_sc = best3_sc
	if best.is_empty():
		return ordered[0] if not ordered.is_empty() else moves[0]
	return best[rng.randi_range(0, best.size() - 1)]


func _negamax(rules: MangqiKamRules, depth: int, alpha: int, beta: int, ply: int) -> int:
	var S := MangqiKamAiSupport
	if Time.get_ticks_msec() >= _deadline:
		_timed_out = true
		return _evaluate(rules)
	var stm: int = rules.side_to_move
	if rules.board.find_general(stm as MangqiKamPiece.ColorSide).x < 0:
		return -MATE + ply
	var moves: Array = rules.get_legal_moves(stm)
	moves = S.filter_sacrifice(rules, moves, _viewer)
	if moves.is_empty():
		return -MATE + ply
	if depth <= 0:
		return _evaluate(rules)
	var ordered: Array = _order_moves(rules, moves)
	var cap: int = mini(BRANCH_CAP, ordered.size())
	var best := -9999999
	for i in cap:
		if Time.get_ticks_msec() >= _deadline:
			_timed_out = true
			break
		var mv: MangqiKamMove = ordered[i]
		if S.would_reach_perpetual_limit(rules, mv, _viewer) and not S.is_immediate_win(rules, mv, _viewer):
			var sc_bad := -MATE + 200
			if sc_bad > best:
				best = sc_bad
			continue
		var u = S.apply_honest(rules, mv, _viewer)
		var sc: int
		if rules.get_legal_moves(rules.side_to_move).is_empty():
			sc = MATE - ply
		else:
			sc = -_negamax(rules, depth - 1, -beta, -alpha, ply + 1)
		S.undo_honest(rules, u)
		if sc > best:
			best = sc
		if sc > alpha:
			alpha = sc
		if alpha >= beta:
			break
	if best == -9999999:
		return _evaluate(rules)
	return best


func _find_mate_in_two(rules: MangqiKamRules, moves: Array) -> MangqiKamMove:
	var S := MangqiKamAiSupport
	# Only checking moves: a quiet capture almost never is mate in 2, and scanning them blows the budget.
	var cands: Array = []
	for m0 in moves:
		var m: MangqiKamMove = m0
		if S.gives_check(rules, m, _viewer):
			cands.append(m)
	var found: MangqiKamMove = null
	for m0 in cands:
		if Time.get_ticks_msec() >= _deadline:
			break
		var mv: MangqiKamMove = m0
		if S.is_immediate_win(rules, mv, _viewer):
			continue
		var u = S.apply_honest(rules, mv, _viewer)
		var opp_moves: Array = rules.get_legal_moves(rules.side_to_move)
		var all_mated := not opp_moves.is_empty()
		if opp_moves.is_empty():
			all_mated = false
		else:
			for om0 in opp_moves:
				if Time.get_ticks_msec() >= _deadline:
					all_mated = false
					break
				var om: MangqiKamMove = om0
				var u2 = S.apply_honest(rules, om, _viewer)
				var we_mate := false
				for km0 in rules.get_legal_moves(rules.side_to_move):
					if S.is_immediate_win(rules, km0 as MangqiKamMove, _viewer):
						we_mate = true
						break
				S.undo_honest(rules, u2)
				if not we_mate:
					all_mated = false
					break
		S.undo_honest(rules, u)
		if all_mated:
			found = mv
			break
	return found


func _evaluate(rules: MangqiKamRules) -> int:
	var S := MangqiKamAiSupport
	var stm: int = rules.side_to_move
	var sc: int = S.evaluate_material_crossing(rules, stm, _viewer, 40, 32)
	if rules.is_in_check(stm):
		sc -= 90
	# Opening vs later: development of revealed soldiers / horses, keep palace.
	var dark: int = S.count_dark(rules)
	if dark >= 16:
		sc += _opening_structure(rules, stm)
	# 40-ply draw pressure.
	if rules.no_capture_plies >= 24:
		# If ahead, nudge toward contact; if behind, slightly prefer quiet.
		var lead: int = S.evaluate_material_crossing(rules, stm, _viewer, 0, 0)
		if lead > 250:
			sc += 15
		elif lead < -250:
			sc -= 10
	return sc


func _opening_structure(rules: MangqiKamRules, stm: int) -> int:
	var s := 0
	# Penalize leaving the central file empty of our blockers when general sits on file 4.
	var g: Vector2i = rules.board.find_general(stm as MangqiKamPiece.ColorSide)
	if g.x == 4:
		var blockers := 0
		var lo: int = 1 if stm == MangqiKamPiece.ColorSide.BLACK else 5
		var hi: int = 4 if stm == MangqiKamPiece.ColorSide.BLACK else 8
		for y in range(lo, hi + 1):
			if rules.board.get_piece(4, y) != null:
				blockers += 1
		if blockers == 0:
			s -= 22
	# Keep at least one dark advisor / elephant.
	var guards := 0
	for x in MangqiKamBoard.W:
		for y in MangqiKamBoard.H:
			var p: MangqiKamPiece = rules.board.get_piece(x, y)
			if p == null or p.color != stm:
				continue
			if p.is_revealed:
				continue
			var at: int = rules.board.effective_type(p, x, y)
			if at == MangqiKamPiece.Type.ADVISOR or at == MangqiKamPiece.Type.ELEPHANT:
				guards += 1
	if guards == 0:
		s -= 18
	return s


func _root_opening_adjust(rules: MangqiKamRules, mv: MangqiKamMove) -> int:
	# Grok §3.1 applied at the root: not a copy of Gemini mid weights.
	var S := MangqiKamAiSupport
	if S.count_dark(rules) < 16:
		# Mid / late: small crossing already in eval. Slight bonus to press with revealed advisors.
		var mover: MangqiKamPiece = rules.board.get_piece(mv.from_x, mv.from_y)
		if mover != null and mover.is_revealed:
			if mover.type in [MangqiKamPiece.Type.ADVISOR, MangqiKamPiece.Type.ELEPHANT]:
				if MangqiKamBoard.crossed_river(mv.to_y, mover.color):
					return 18
		return 0
	var mover2: MangqiKamPiece = rules.board.get_piece(mv.from_x, mv.from_y)
	if mover2 == null:
		return 0
	var victim: MangqiKamPiece = rules.board.get_piece(mv.to_x, mv.to_y)
	var adj := 0
	var et: int = S.assumed_of_mover(rules, mv)
	if not mover2.is_revealed:
		if et == MangqiKamPiece.Type.SOLDIER:
			# 中兵優先；邊兵較不急。
			if mv.from_x == 4:
				adj += 40
			elif mv.from_x in [2, 6]:
				adj += 18
			else:
				adj += 8
		elif et == MangqiKamPiece.Type.HORSE:
			# 馬作早期發展，不同於 Gemini 把馬放在兵之後的中低優先。
			adj += 28
		elif et == MangqiKamPiece.Type.CANNON:
			if victim != null:
				adj += 16
			else:
				adj -= 20  # 無根空翻更謹慎
		elif et == MangqiKamPiece.Type.CHARIOT:
			if victim == null:
				adj -= 48
		elif et == MangqiKamPiece.Type.ADVISOR or et == MangqiKamPiece.Type.ELEPHANT:
			adj -= 22  # 開局偏守，無需要不早亮
	return adj


func _order_moves(rules: MangqiKamRules, moves: Array) -> Array:
	var S := MangqiKamAiSupport
	var scored: Array = []
	for m0 in moves:
		var mv: MangqiKamMove = m0
		var k := 0
		var victim: MangqiKamPiece = rules.board.get_piece(mv.to_x, mv.to_y)
		if victim != null:
			if victim.is_revealed and victim.type == MangqiKamPiece.Type.GENERAL:
				k += 100000
			elif victim.is_revealed:
				k += MangqiKamPiece.type_value(victim.type)
			else:
				k += S.assumed_value_at(mv.to_x, mv.to_y, victim.color)
		var et: int = S.assumed_of_mover(rules, mv)
		if et == MangqiKamPiece.Type.SOLDIER and mv.from_x == 4:
			k += 5
		if et == MangqiKamPiece.Type.HORSE:
			k += 4
		scored.append({"m": mv, "s": k})
	scored.sort_custom(func(a, b): return a["s"] > b["s"])
	var out: Array = []
	for row in scored:
		out.append(row["m"])
	return out
