## 經典 PvAI 新 Gemini（2026-11-14）：限時迭代加深 Alpha-Beta + 吃子靜止搜尋。
## 前期／中期（剩餘暗子 >6）不讀未翻格真身；殘局 ≤6 改全知真身（Jacky 裁定）。
## 翻棋：硬過濾後 top-K 淺搜。不是 2026-10-18 V3 舊弱版（無除將立車、無固定 depth=6）。
## 規格：Docs/GEMINI_AI_SPEC_DRAFT_20261114.md。對局中不呼叫外部模型或 Python。
class_name MangqiGeminiAi
extends RefCounted

const ENGINE_GENERATION := 20261114
const ENDGAME_DARK_THRESHOLD := 6
const BUDGET_MS := 800
const MAIN_MIN_MS := 500
const FLIP_TOP_K := 4
const QS_MAX_DEPTH := 4
const ID_MAX_DEPTH := 12
const REP_PENALTY := 150
const CHASE_AFTER_WARN_PENALTY := 480
const SUICIDE_FLIP_EV_THRESHOLD := -280
const ROOT_FLIP_INFO_BONUS := 18
const ROOT_FLIP_SELF_THREAT_PENALTY := 360

## 評估起點（不鎖產品 Elo，不照搬 V3 除將立車／將 950 車 1000）。
const BASE_VALUE := {
	MangqiPiece.Type.SOLDIER: 120,
	MangqiPiece.Type.ELEPHANT: 200,
	MangqiPiece.Type.ADVISOR: 250,
	MangqiPiece.Type.CANNON: 420,
	MangqiPiece.Type.HORSE: 620,
	MangqiPiece.Type.CHARIOT: 900,
	MangqiPiece.Type.GENERAL: 1000,
}

const ROSTER_COUNTS := {
	MangqiPiece.Type.GENERAL: 1,
	MangqiPiece.Type.CHARIOT: 2,
	MangqiPiece.Type.HORSE: 2,
	MangqiPiece.Type.CANNON: 2,
	MangqiPiece.Type.ADVISOR: 2,
	MangqiPiece.Type.ELEPHANT: 2,
	MangqiPiece.Type.SOLDIER: 5,
}

const _ALL_TYPES := [
	MangqiPiece.Type.GENERAL,
	MangqiPiece.Type.CHARIOT,
	MangqiPiece.Type.HORSE,
	MangqiPiece.Type.CANNON,
	MangqiPiece.Type.ADVISOR,
	MangqiPiece.Type.ELEPHANT,
	MangqiPiece.Type.SOLDIER,
]

const SOLDIER_PRESS_DIST1 := 160
const SOLDIER_PRESS_DIST2 := 90
const SOLDIER_PRESS_DIST3 := 35
const SOLDIER_ENEMY_GEN_BASE := 80
const CORNER_HIGH_PENALTY := 40
const EDGE_HIGH_PENALTY := 12
const CENTER_CONTROL_BONUS := 22
const MOBILITY_UNIT := 6
const HANG_FRAC_NUM := 1
const HANG_FRAC_DEN := 2

const _DX := [1, -1, 0, 0]
const _DY := [0, 0, 1, -1]
const _CORNER_CELLS := [
	Vector2i(0, 0), Vector2i(7, 0), Vector2i(0, 3), Vector2i(7, 3)
]
const _CENTER_CELLS := [
	Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1),
	Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2),
]

var _rng: RandomNumberGenerator
var chase_ref: MangqiChaseDelay = null
var restrict_to_legal: Array = []
var history_states: Array = []
var _validator: MangqiMoveValidator = MangqiMoveValidator.new()

## 搜尋期間狀態
var _perfect_info: bool = false
var _deadline_ms: int = 0
var _aborted: bool = false
var last_perfect_info: bool = false
var debug_read_hidden_type: bool = false
var last_search_ms: int = 0
var last_completed_depth: int = 0
var last_flip_searched: int = 0

var _ever_revealed: Dictionary = {}
var _seen_ids: Dictionary = {}


func _init(rng: RandomNumberGenerator = null) -> void:
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()
	history_states = []
	_ever_revealed = {}
	_seen_ids = {}


func record_state(board: MangqiBoard) -> void:
	_observe_revealed(board)
	history_states.append(_visible_hash(board))
	while history_states.size() > 30:
		history_states.pop_front()


func _clip_legal(legal: Array) -> Array:
	if restrict_to_legal.is_empty() or legal.is_empty():
		return legal
	var out: Array = []
	for m in legal:
		if m == null:
			continue
		for a in restrict_to_legal:
			if a == null:
				continue
			if (
				int(a.from_x) == int(m.from_x)
				and int(a.from_y) == int(m.from_y)
				and int(a.to_x) == int(m.to_x)
				and int(a.to_y) == int(m.to_y)
				and bool(a.is_flip) == bool(m.is_flip)
			):
				out.append(m)
				break
	return out


func choose_move(board: MangqiBoard, side: MangqiPiece.ColorSide, chase: MangqiChaseDelay = null) -> MangqiMove:
	chase_ref = chase
	debug_read_hidden_type = false
	last_completed_depth = 0
	last_flip_searched = 0
	var t0: int = Time.get_ticks_msec()
	_observe_revealed(board)
	var dark: int = MangqiAiEval.count_dark(board)
	_perfect_info = dark <= ENDGAME_DARK_THRESHOLD
	last_perfect_info = _perfect_info
	var legal: Array = _validator.get_legal_moves(board, side)
	legal = _clip_legal(legal)
	if legal.is_empty():
		last_search_ms = Time.get_ticks_msec() - t0
		return null
	legal = _filter_chase_third_loss(board, side, legal)
	if legal.is_empty():
		last_search_ms = Time.get_ticks_msec() - t0
		return null
	legal = MangqiAiEval.filter_sacrifice_moves(board, side, legal)
	if legal.is_empty():
		last_search_ms = Time.get_ticks_msec() - t0
		return null

	var actions: Array = []
	var flips: Array = []
	for m in legal:
		if m.is_flip:
			flips.append(m)
		else:
			actions.append(m)

	var has_alt_for_flip: bool = legal.size() > 1
	if not flips.is_empty():
		flips = _hard_filter_suicide_flips(board, side, flips, has_alt_for_flip)
	if actions.is_empty() and flips.is_empty():
		# 過濾後若空，退回原合法著（不應發生；保底）。
		flips = []
		for m2 in legal:
			if m2.is_flip:
				flips.append(m2)
			else:
				actions.append(m2)

	_deadline_ms = t0 + BUDGET_MS
	_aborted = false

	var best: MangqiMove = null
	var best_score: int = -1000000000
	var work: MangqiBoard = board.clone()

	var main_deadline: int = _deadline_ms
	if not flips.is_empty() and not actions.is_empty():
		main_deadline = t0 + MAIN_MIN_MS

	if not actions.is_empty():
		var id_res: Dictionary = _iterative_deepen(work, actions, side, main_deadline)
		best = id_res.get("move")
		best_score = int(id_res.get("score", -1000000000))

	var leftover: int = _deadline_ms - Time.get_ticks_msec()
	if not flips.is_empty() and leftover > 8:
		var ranked: Array = _rank_flips_by_ev(work, side, flips)
		var k: int = mini(FLIP_TOP_K, ranked.size())
		var per: int = maxi(8, leftover / maxi(1, k))
		for i in k:
			if Time.get_ticks_msec() >= _deadline_ms:
				break
			var entry: Dictionary = ranked[i]
			var fm: MangqiMove = entry["move"]
			var ev0: int = int(entry["ev"])
			var flip_deadline: int = mini(_deadline_ms, Time.get_ticks_msec() + per)
			var fscore: int = _shallow_search_flip(work, fm, side, ev0, flip_deadline)
			last_flip_searched += 1
			if fscore > best_score or best == null:
				best_score = fscore
				best = fm
	elif not flips.is_empty() and best == null:
		var ranked2: Array = _rank_flips_by_ev(work, side, flips)
		if not ranked2.is_empty():
			best = ranked2[0]["move"]
			best_score = int(ranked2[0]["ev"])

	if best == null:
		best = legal[_rng.randi_range(0, legal.size() - 1)]
	best = MangqiAiEval.apply_sacrifice_gate(board, side, legal, best)
	last_search_ms = Time.get_ticks_msec() - t0
	return best


func _iterative_deepen(board: MangqiBoard, moves: Array, side: MangqiPiece.ColorSide, deadline: int) -> Dictionary:
	var ordered: Array = _sort_moves_mvv_lva(board, moves)
	var best_move: MangqiMove = ordered[0]
	var best_score: int = _static_action_score(board, best_move, side)
	# 先做 1-ply，保證有著可退。
	var ply1: Dictionary = _root_search_depth(board, ordered, side, 1, deadline)
	if ply1.get("move") != null and not bool(ply1.get("aborted_empty", false)):
		best_move = ply1["move"]
		best_score = int(ply1["score"])
		if int(ply1.get("completed_depth", 0)) >= 1:
			last_completed_depth = 1
		# 把上一層最佳放到最前
		ordered = _move_to_front(ordered, best_move)
	for depth in range(2, ID_MAX_DEPTH + 1):
		if Time.get_ticks_msec() >= deadline:
			break
		var res: Dictionary = _root_search_depth(board, ordered, side, depth, deadline)
		if res.get("move") != null and bool(res.get("completed", false)):
			best_move = res["move"]
			best_score = int(res["score"])
			last_completed_depth = depth
			ordered = _move_to_front(ordered, best_move)
		else:
			break
	return {"move": best_move, "score": best_score}


func _root_search_depth(
	board: MangqiBoard,
	moves: Array,
	side: MangqiPiece.ColorSide,
	depth: int,
	deadline: int
) -> Dictionary:
	var saved_deadline: int = _deadline_ms
	_deadline_ms = deadline
	_aborted = false
	var best_score: int = -1000000000
	var best: Array = []
	var alpha: int = -1000000
	var beta: int = 1000000
	for m in moves:
		if Time.get_ticks_msec() >= _deadline_ms:
			_aborted = true
			break
		var chase_pen: int = _chase_penalty(board, m, side, true)
		var undo: Dictionary = _make_search_move(board, m)
		var h: String = _visible_hash(board)
		var rep: int = REP_PENALTY if _history_count(h) >= 2 else 0
		var child: int = _negamax(board, depth - 1, -beta, -alpha, _opposite(side), false)
		var score: int = -child - rep - chase_pen
		_undo_search_move(board, m, undo)
		if _aborted:
			break
		if score > best_score:
			best_score = score
			best.clear()
			best.append(m)
		elif score == best_score:
			best.append(m)
		if score > alpha:
			alpha = score
	_deadline_ms = saved_deadline
	if best.is_empty():
		return {"move": null, "score": best_score, "completed": false, "aborted_empty": true, "completed_depth": 0}
	var pick: MangqiMove = best[_rng.randi_range(0, best.size() - 1)]
	return {
		"move": pick,
		"score": best_score,
		"completed": not _aborted,
		"aborted_empty": false,
		"completed_depth": depth if not _aborted else 0,
	}


func _negamax(
	board: MangqiBoard,
	depth: int,
	alpha: int,
	beta: int,
	side: MangqiPiece.ColorSide,
	in_qs: bool
) -> int:
	if Time.get_ticks_msec() >= _deadline_ms:
		_aborted = true
		return _evaluate(board, side)
	var my_alive: int = _alive_count(board, side)
	var opp: MangqiPiece.ColorSide = _opposite(side)
	var opp_alive: int = _alive_count(board, opp)
	if opp_alive == 0:
		return 100000
	if my_alive == 0:
		return -100000
	if depth <= 0:
		return _quiescence(board, alpha, beta, side, QS_MAX_DEPTH)
	var moves: Array = _search_actions(board, side, false)
	if moves.is_empty():
		# 只能翻或無著：停在評估（內層不展翻棋）。
		return _evaluate(board, side)
	moves = _sort_moves_mvv_lva(board, moves)
	var best: int = -1000000000
	for m in moves:
		if Time.get_ticks_msec() >= _deadline_ms:
			_aborted = true
			break
		var chase_pen: int = _chase_penalty(board, m, side, false)
		var undo: Dictionary = _make_search_move(board, m)
		var h: String = _visible_hash(board)
		var rep: int = REP_PENALTY if _history_count(h) >= 2 else 0
		var score: int = -_negamax(board, depth - 1, -beta, -alpha, opp, false)
		score -= rep
		score -= chase_pen
		_undo_search_move(board, m, undo)
		if score > best:
			best = score
		if score > alpha:
			alpha = score
		if alpha >= beta:
			break
	if best == -1000000000:
		return _evaluate(board, side)
	return best


func _quiescence(board: MangqiBoard, alpha: int, beta: int, side: MangqiPiece.ColorSide, qs_depth: int) -> int:
	if Time.get_ticks_msec() >= _deadline_ms:
		_aborted = true
		return _evaluate(board, side)
	var opp: MangqiPiece.ColorSide = _opposite(side)
	if _alive_count(board, opp) == 0:
		return 100000
	if _alive_count(board, side) == 0:
		return -100000
	var stand: int = _evaluate(board, side)
	if qs_depth <= 0:
		return stand
	if stand >= beta:
		return stand
	if stand > alpha:
		alpha = stand
	var caps: Array = _search_actions(board, side, true)
	if caps.is_empty():
		return stand
	caps = _sort_moves_mvv_lva(board, caps)
	for m in caps:
		if Time.get_ticks_msec() >= _deadline_ms:
			_aborted = true
			break
		var undo: Dictionary = _make_search_move(board, m)
		var score: int = -_quiescence(board, -beta, -alpha, opp, qs_depth - 1)
		_undo_search_move(board, m, undo)
		if score >= beta:
			return score
		if score > alpha:
			alpha = score
	return alpha


func _search_actions(board: MangqiBoard, side: MangqiPiece.ColorSide, captures_only: bool) -> Array:
	var all: Array = _validator.get_legal_moves(board, side)
	var out: Array = []
	for m in all:
		if m.is_flip:
			continue
		if captures_only and not m.is_capture:
			continue
		out.append(m)
	return out


func _static_action_score(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> int:
	var chase_pen: int = _chase_penalty(board, move, side, true)
	var undo: Dictionary = _make_search_move(board, move)
	var s: int = _evaluate(board, side) - chase_pen
	_undo_search_move(board, move, undo)
	return s


func _shallow_search_flip(
	board: MangqiBoard,
	flip: MangqiMove,
	side: MangqiPiece.ColorSide,
	ev_fallback: int,
	deadline: int
) -> int:
	if _perfect_info:
		var saved: int = _deadline_ms
		_deadline_ms = deadline
		var undo: Dictionary = _make_search_move(board, flip)
		_observe_revealed(board)
		var flipped: MangqiPiece = board.get_piece(flip.from_x, flip.from_y)
		var score: int = _evaluate(board, side) + ROOT_FLIP_INFO_BONUS
		if (
			flipped != null
			and flipped.is_on_board
			and flipped.color == side
			and _is_under_immediate_threat(board, flip.from_x, flip.from_y)
			and not _can_recapture_from(board, flip.from_x, flip.from_y, side)
		):
			score -= ROOT_FLIP_SELF_THREAT_PENALTY
		# 揭示後淺層走明子。
		if Time.get_ticks_msec() < _deadline_ms:
			var child: int = _negamax(board, 2, -1000000, 1000000, _opposite(side), false)
			score = -child + ROOT_FLIP_INFO_BONUS
		_undo_search_move(board, flip, undo)
		_deadline_ms = saved
		return score

	# 不完美：對剩餘池各身分做期望淺搜／靜態分，不讀該格真身。
	var groups: Array = _pool_groups()
	if groups.is_empty():
		return ev_fallback
	var saved2: int = _deadline_ms
	_deadline_ms = deadline
	var acc: float = 0.0
	var wsum: int = 0
	# 時間不夠就退回靜態 EV。
	var use_search: bool = (deadline - Time.get_ticks_msec()) > 20
	for g in groups:
		if Time.get_ticks_msec() >= _deadline_ms:
			break
		var w: int = int(g["count"])
		var typ: MangqiPiece.Type = g["type"]
		var col: MangqiPiece.ColorSide = g["color"]
		var hypo: Dictionary = _hypo_reveal(board, flip, typ, col)
		var sc: int
		if use_search and Time.get_ticks_msec() < _deadline_ms:
			var child2: int = _negamax(board, 1, -1000000, 1000000, _opposite(side), false)
			sc = -child2
		else:
			sc = _evaluate(board, side)
		sc += ROOT_FLIP_INFO_BONUS
		var flipped2: MangqiPiece = board.get_piece(flip.from_x, flip.from_y)
		if (
			flipped2 != null
			and flipped2.is_on_board
			and int(flipped2.color) == int(side)
			and _is_under_immediate_threat(board, flip.from_x, flip.from_y)
			and not _can_recapture_from(board, flip.from_x, flip.from_y, side)
		):
			sc -= ROOT_FLIP_SELF_THREAT_PENALTY
		_hypo_restore(board, flip, hypo)
		acc += float(sc) * float(w)
		wsum += w
	_deadline_ms = saved2
	if wsum <= 0:
		return ev_fallback
	return int(acc / float(wsum))


func _rank_flips_by_ev(board: MangqiBoard, side: MangqiPiece.ColorSide, flips: Array) -> Array:
	var ranked: Array = []
	for m in flips:
		var ev: int = _flip_expected_score(board, m, side)
		ranked.append({"move": m, "ev": ev})
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["ev"]) > int(b["ev"])
	)
	return ranked


func _flip_expected_score(board: MangqiBoard, flip: MangqiMove, side: MangqiPiece.ColorSide) -> int:
	if _perfect_info:
		var hypo_true: Dictionary = _make_search_move(board, flip)
		var sc: int = _evaluate(board, side) + ROOT_FLIP_INFO_BONUS
		var p: MangqiPiece = board.get_piece(flip.from_x, flip.from_y)
		if (
			p != null
			and p.is_on_board
			and p.color == side
			and _is_under_immediate_threat(board, flip.from_x, flip.from_y)
			and not _can_recapture_from(board, flip.from_x, flip.from_y, side)
		):
			sc -= ROOT_FLIP_SELF_THREAT_PENALTY
		_undo_search_move(board, flip, hypo_true)
		return sc + _flip_cell_pos_bonus(flip.from_x, flip.from_y)
	var groups: Array = _pool_groups()
	if groups.is_empty():
		return _flip_cell_pos_bonus(flip.from_x, flip.from_y)
	var acc: float = 0.0
	var wsum: int = 0
	for g in groups:
		var w: int = int(g["count"])
		var typ: MangqiPiece.Type = g["type"]
		var col: MangqiPiece.ColorSide = g["color"]
		var hypo: Dictionary = _hypo_reveal(board, flip, typ, col)
		var sc2: int = _evaluate(board, side) + ROOT_FLIP_INFO_BONUS
		var p2: MangqiPiece = board.get_piece(flip.from_x, flip.from_y)
		if (
			p2 != null
			and p2.is_on_board
			and int(p2.color) == int(side)
			and _is_under_immediate_threat(board, flip.from_x, flip.from_y)
			and not _can_recapture_from(board, flip.from_x, flip.from_y, side)
		):
			sc2 -= ROOT_FLIP_SELF_THREAT_PENALTY
		_hypo_restore(board, flip, hypo)
		acc += float(sc2) * float(w)
		wsum += w
	if wsum <= 0:
		return _flip_cell_pos_bonus(flip.from_x, flip.from_y)
	return int(acc / float(wsum)) + _flip_cell_pos_bonus(flip.from_x, flip.from_y)


func _flip_cell_pos_bonus(x: int, y: int) -> int:
	if _is_center(x, y):
		return 8
	if _is_corner(x, y):
		return -6
	if _is_edge(x, y):
		return -2
	return 0


func _hard_filter_suicide_flips(board: MangqiBoard, side: MangqiPiece.ColorSide, flips: Array, has_alt: bool) -> Array:
	if not has_alt or flips.is_empty():
		return flips
	var kept: Array = []
	var dropped_any := false
	for m in flips:
		if _is_suicide_flip(board, side, m):
			dropped_any = true
			continue
		kept.append(m)
	if kept.is_empty():
		return flips
	if dropped_any:
		return kept
	return flips


func _is_suicide_flip(board: MangqiBoard, side: MangqiPiece.ColorSide, flip: MangqiMove) -> bool:
	# 硬過濾：期望或最差合理情況翻出立刻被吃又無足夠補償。
	# 不是「緊貼敵車一律不翻」（己將貼敵車可反吃則不禁）。
	var enemies: Array = _adjacent_revealed_enemies(board, flip.from_x, flip.from_y, side)
	if enemies.is_empty():
		return false
	if _perfect_info:
		var p: MangqiPiece = board.get_piece(flip.from_x, flip.from_y)
		if p == null or not p.is_on_board:
			return false
		debug_read_hidden_type = true
		var net: int = _flip_identity_immediate_net(board, flip, side, p.type, p.color, enemies)
		return net <= SUICIDE_FLIP_EV_THRESHOLD
	var groups: Array = _pool_groups()
	if groups.is_empty():
		return false
	var acc: float = 0.0
	var wsum: int = 0
	var bad_w: int = 0
	var worst_reasonable: int = 1000000
	var reasonable_floor_w: int = 0
	for g in groups:
		reasonable_floor_w = maxi(reasonable_floor_w, int(g["count"]))
	# 「最差合理」：權重至少為最大組的一半，或佔比 ≥ ~15%。
	var min_reason: int = 1
	var tw: int = 0
	for g2 in groups:
		tw += int(g2["count"])
	if tw > 0:
		min_reason = maxi(1, int(ceil(float(tw) * 0.15)))
		min_reason = mini(min_reason, maxi(1, reasonable_floor_w))
	for g in groups:
		var w: int = int(g["count"])
		var net2: int = _flip_identity_immediate_net(board, flip, side, g["type"], g["color"], enemies)
		acc += float(net2) * float(w)
		wsum += w
		if net2 <= SUICIDE_FLIP_EV_THRESHOLD:
			bad_w += w
			if w >= min_reason and net2 < worst_reasonable:
				worst_reasonable = net2
	if wsum <= 0:
		return false
	var ev: int = int(acc / float(wsum))
	if ev <= SUICIDE_FLIP_EV_THRESHOLD:
		return true
	if worst_reasonable <= SUICIDE_FLIP_EV_THRESHOLD and bad_w * 2 >= wsum:
		return true
	return false


func _flip_identity_immediate_net(
	board: MangqiBoard,
	flip: MangqiMove,
	side: MangqiPiece.ColorSide,
	typ: MangqiPiece.Type,
	col: MangqiPiece.ColorSide,
	enemies: Array
) -> int:
	# 只看「翻出當下」是否立刻被鄰敵吃、有無反吃補償。不改盤。
	if int(col) != int(side):
		# 翻出敵子：對手下一步才走，不視為自殺翻。
		return 20
	var me := MangqiPiece.new(typ, col, true)
	var eaten := false
	var recap := 0
	for e in enemies:
		var ep: MangqiPiece = e
		if ep == null or not ep.is_on_board or not ep.is_revealed:
			continue
		if MangqiCaptureRules.can_capture(ep, me):
			eaten = true
			if MangqiCaptureRules.can_capture(me, ep):
				recap = maxi(recap, _base_value(ep.type))
	if not eaten:
		return 30
	var my_v: int = _base_value(typ)
	# 能反吃且補償足夠（例如將吃車）→ 非自殺。
	if recap >= my_v:
		return recap - my_v + 10
	if recap > 0:
		return recap - my_v
	return -my_v


func _adjacent_revealed_enemies(board: MangqiBoard, x: int, y: int, side: MangqiPiece.ColorSide) -> Array:
	var out: Array = []
	for d in 4:
		var nx: int = x + _DX[d]
		var ny: int = y + _DY[d]
		if not board.is_in_bounds(nx, ny):
			continue
		var p: MangqiPiece = board.get_piece(nx, ny)
		if p == null or not p.is_on_board or not p.is_revealed:
			continue
		if p.color == side:
			continue
		out.append(p)
	return out


func _can_recapture_from(board: MangqiBoard, x: int, y: int, side: MangqiPiece.ColorSide) -> bool:
	var me: MangqiPiece = board.get_piece(x, y)
	if me == null or not me.is_on_board or not me.is_revealed or me.color != side:
		return false
	for d in 4:
		var nx: int = x + _DX[d]
		var ny: int = y + _DY[d]
		if not board.is_in_bounds(nx, ny):
			continue
		var e: MangqiPiece = board.get_piece(nx, ny)
		if e == null or not e.is_on_board or not e.is_revealed or e.color == side:
			continue
		if MangqiCaptureRules.can_capture(e, me) and MangqiCaptureRules.can_capture(me, e):
			return true
	return false


func _evaluate(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var opp: MangqiPiece.ColorSide = _opposite(side)
	if _alive_count(board, opp) == 0:
		return 100000
	if _alive_count(board, side) == 0:
		return -100000
	var score: int = 0
	var my_gen = null
	var opp_gen = null
	var my_revealed: int = 0
	var opp_revealed: int = 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				continue
			if not p.is_revealed and not _perfect_info:
				continue
			if not p.is_revealed and _perfect_info:
				debug_read_hidden_type = true
			var v: int = _base_value(p.type)
			var sign: int = 1 if p.color == side else -1
			if p.color == side:
				my_revealed += 1
				if p.type == MangqiPiece.Type.GENERAL:
					my_gen = Vector2i(x, y)
			else:
				opp_revealed += 1
				if p.type == MangqiPiece.Type.GENERAL:
					opp_gen = Vector2i(x, y)
			score += sign * v
			# 位置項（僅已知身分的子）。
			if _is_horse_or_above(p.type):
				var corner_pen: int = CORNER_HIGH_PENALTY
				# 殘局收網可壓過角罰：對方已知子很少時減輕。
				if opp_revealed <= 3 and my_revealed + opp_revealed <= 8:
					corner_pen = CORNER_HIGH_PENALTY / 4
				if _is_corner(x, y):
					score -= sign * corner_pen
				elif _is_edge(x, y):
					score -= sign * EDGE_HIGH_PENALTY
			if _is_cannon_or_above(p.type) and _is_center(x, y):
				score += sign * CENTER_CONTROL_BONUS
	# 未翻子：用記牌池期望，不讀該格真身。
	if not _perfect_info:
		for g in _pool_groups():
			var gv: int = _base_value(g["type"])
			if g["color"] == side:
				score += gv * int(g["count"])
			else:
				score -= gv * int(g["count"])
	# 兵逼將／敵將在則卒升值（只對已知將與已知卒）。
	if opp_gen != null:
		for x2 in MangqiBoard.WIDTH:
			for y2 in MangqiBoard.HEIGHT:
				var s: MangqiPiece = board.get_piece(x2, y2)
				if s == null or not s.is_on_board:
					continue
				if not s.is_revealed and not _perfect_info:
					continue
				if not s.is_revealed and _perfect_info:
					debug_read_hidden_type = true
				if s.color != side or s.type != MangqiPiece.Type.SOLDIER:
					continue
				score += SOLDIER_ENEMY_GEN_BASE
				var dist: int = absi(x2 - opp_gen.x) + absi(y2 - opp_gen.y)
				if dist == 1:
					score += SOLDIER_PRESS_DIST1
				elif dist == 2:
					score += SOLDIER_PRESS_DIST2
				elif dist == 3:
					score += SOLDIER_PRESS_DIST3
	# 懸子與將被卒鄰威脅。
	for x3 in MangqiBoard.WIDTH:
		for y3 in MangqiBoard.HEIGHT:
			var q: MangqiPiece = board.get_piece(x3, y3)
			if q == null or not q.is_on_board or not q.is_revealed or q.color != side:
				continue
			if _is_under_immediate_threat(board, x3, y3):
				var hang: int = _base_value(q.type) * HANG_FRAC_NUM / HANG_FRAC_DEN
				if q.type == MangqiPiece.Type.GENERAL:
					hang = _base_value(q.type)
					# 將被可見卒鄰威脅：更重。
					for d in 4:
						var sx: int = x3 + _DX[d]
						var sy: int = y3 + _DY[d]
						if not board.is_in_bounds(sx, sy):
							continue
						var sp: MangqiPiece = board.get_piece(sx, sy)
						if (
							sp != null
							and sp.is_on_board
							and sp.is_revealed
							and sp.color != side
							and sp.type == MangqiPiece.Type.SOLDIER
						):
							hang += 280
							break
				score -= hang
	# 輕量機動性（只數已知明子四向）。
	score += _cheap_mobility(board, side) * MOBILITY_UNIT
	score -= _cheap_mobility(board, opp) * MOBILITY_UNIT
	return score


func _cheap_mobility(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var n: int = 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed or p.color != side:
				continue
			for d in 4:
				var nx: int = x + _DX[d]
				var ny: int = y + _DY[d]
				if not board.is_in_bounds(nx, ny):
					continue
				var t: MangqiPiece = board.get_piece(nx, ny)
				if t == null:
					n += 1
				elif t.is_on_board and t.is_revealed and t.color != side and MangqiCaptureRules.can_capture(p, t):
					n += 2
	return n


func _alive_count(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var n: int = 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				continue
			if p.is_revealed:
				if p.color == side:
					n += 1
			elif _perfect_info:
				debug_read_hidden_type = true
				if p.color == side:
					n += 1
	if not _perfect_info:
		for g in _pool_groups():
			if g["color"] == side:
				n += int(g["count"])
	return n


func _observe_revealed(board: MangqiBoard) -> void:
	if board == null:
		return
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed:
				continue
			if _seen_ids.has(p.id):
				continue
			_seen_ids[p.id] = true
			var key := "%d_%d" % [int(p.color), int(p.type)]
			_ever_revealed[key] = int(_ever_revealed.get(key, 0)) + 1


func _pool_groups() -> Array:
	# 記牌：完整編制 − 曾經翻開（含已翻後被吃）。不掃描未翻格真身。
	var groups: Array = []
	for color in [MangqiPiece.ColorSide.RED, MangqiPiece.ColorSide.BLACK]:
		for typ in _ALL_TYPES:
			var cap: int = int(ROSTER_COUNTS[typ])
			var key := "%d_%d" % [int(color), int(typ)]
			var seen: int = int(_ever_revealed.get(key, 0))
			var left: int = cap - seen
			if left > 0:
				groups.append({"type": typ, "color": color, "count": left})
	return groups


func _base_value(t: MangqiPiece.Type) -> int:
	return int(BASE_VALUE[t])


func _is_corner(x: int, y: int) -> bool:
	for c in _CORNER_CELLS:
		if c.x == x and c.y == y:
			return true
	return false


func _is_center(x: int, y: int) -> bool:
	for c in _CENTER_CELLS:
		if c.x == x and c.y == y:
			return true
	return false


func _is_edge(x: int, y: int) -> bool:
	return y == 0 or y == MangqiBoard.HEIGHT - 1 or x == 0 or x == MangqiBoard.WIDTH - 1


func _is_horse_or_above(t: MangqiPiece.Type) -> bool:
	return (
		t == MangqiPiece.Type.HORSE
		or t == MangqiPiece.Type.CHARIOT
		or t == MangqiPiece.Type.GENERAL
	)


func _is_cannon_or_above(t: MangqiPiece.Type) -> bool:
	return (
		t == MangqiPiece.Type.CANNON
		or t == MangqiPiece.Type.HORSE
		or t == MangqiPiece.Type.CHARIOT
		or t == MangqiPiece.Type.GENERAL
	)


func _is_under_immediate_threat(board: MangqiBoard, x: int, y: int) -> bool:
	var me: MangqiPiece = board.get_piece(x, y)
	if me == null or not me.is_on_board or not me.is_revealed:
		return false
	for d in 4:
		var nx: int = x + _DX[d]
		var ny: int = y + _DY[d]
		if not board.is_in_bounds(nx, ny):
			continue
		var enemy: MangqiPiece = board.get_piece(nx, ny)
		if enemy == null or not enemy.is_on_board or not enemy.is_revealed:
			continue
		if enemy.color == me.color:
			continue
		if MangqiCaptureRules.can_capture(enemy, me):
			return true
	return false


func _opposite(side: MangqiPiece.ColorSide) -> MangqiPiece.ColorSide:
	return (
		MangqiPiece.ColorSide.BLACK
		if side == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)


func _score_move_priority(board: MangqiBoard, move: MangqiMove) -> int:
	if move.is_flip:
		return 0
	var attacker: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	var victim: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	if victim != null and victim.is_on_board and victim.is_revealed and attacker != null and attacker.is_revealed:
		return _base_value(victim.type) * 10 - _base_value(attacker.type)
	return 0


func _sort_moves_mvv_lva(board: MangqiBoard, moves: Array) -> Array:
	var copy: Array = moves.duplicate()
	copy.sort_custom(func(a: MangqiMove, b: MangqiMove) -> bool:
		return _score_move_priority(board, a) > _score_move_priority(board, b)
	)
	return copy


func _move_to_front(moves: Array, first: MangqiMove) -> Array:
	if first == null:
		return moves
	var out: Array = [first]
	for m in moves:
		if m == first:
			continue
		if (
			int(m.from_x) == int(first.from_x)
			and int(m.from_y) == int(first.from_y)
			and int(m.to_x) == int(first.to_x)
			and int(m.to_y) == int(first.to_y)
			and bool(m.is_flip) == bool(first.is_flip)
		):
			continue
		out.append(m)
	return out


func _visible_hash(board: MangqiBoard) -> String:
	var res := ""
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				res += "00"
			elif p.is_revealed:
				res += "%d%d" % [int(p.color), int(p.type)]
			elif _perfect_info:
				debug_read_hidden_type = true
				res += "%d%d" % [int(p.color), int(p.type)]
			else:
				res += "DD"
	return res


func _history_count(b_hash: String) -> int:
	var n: int = 0
	for h in history_states:
		if h == b_hash:
			n += 1
	return n


func _make_search_move(board: MangqiBoard, move: MangqiMove) -> Dictionary:
	if move.is_flip:
		var fp: MangqiPiece = board.get_piece(move.from_x, move.from_y)
		var was: bool = fp != null and fp.is_revealed
		if fp != null:
			fp.is_revealed = true
		return {"flip": true, "was_revealed": was}
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	var captured: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	board.set_piece(move.to_x, move.to_y, mover)
	board.set_piece(move.from_x, move.from_y, null)
	if captured != null:
		captured.is_on_board = false
	return {"flip": false, "mover": mover, "captured": captured}


func _undo_search_move(board: MangqiBoard, move: MangqiMove, info: Dictionary) -> void:
	if info.get("flip", false):
		var fp: MangqiPiece = board.get_piece(move.from_x, move.from_y)
		if fp != null:
			fp.is_revealed = bool(info.get("was_revealed", false))
		return
	var mover: MangqiPiece = info.get("mover")
	var captured: MangqiPiece = info.get("captured")
	board.set_piece(move.from_x, move.from_y, mover)
	board.set_piece(move.to_x, move.to_y, captured)
	if captured != null:
		captured.is_on_board = true


func _hypo_reveal(board: MangqiBoard, move: MangqiMove, typ: MangqiPiece.Type, col: MangqiPiece.ColorSide) -> Dictionary:
	var p: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	var info := {
		"type": p.type if p != null else typ,
		"color": p.color if p != null else col,
		"revealed": p != null and p.is_revealed,
	}
	if p != null:
		# 只為還原而讀原值，不把原真身納入決策。
		p.type = typ
		p.color = col
		p.is_revealed = true
	return info


func _hypo_restore(board: MangqiBoard, move: MangqiMove, info: Dictionary) -> void:
	var p: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if p == null:
		return
	p.type = info["type"]
	p.color = info["color"]
	p.is_revealed = bool(info["revealed"])


func _filter_chase_third_loss(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> Array:
	if chase_ref == null:
		return legal
	var kept: Array = []
	var filtered_any := false
	for m in legal:
		if _chase_would_lose(board, m, side):
			filtered_any = true
			continue
		kept.append(m)
	if kept.is_empty():
		return legal
	if filtered_any:
		return kept
	return legal


func _chase_would_lose(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if chase_ref == null or move == null:
		return false
	var p: Dictionary = chase_ref.preview_observe(board, move, int(side))
	return bool(p.get("would_lose", false))


func _chase_penalty(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide, is_root: bool) -> int:
	# 第一警之後重罰同一目標安靜續追；不要在第 4 步就放棄一切追擊。吃子結束追段不罰。
	if chase_ref == null or move == null or move.is_flip:
		return 0
	if move.is_capture:
		return 0
	var preview: Dictionary = chase_ref.preview_observe(board, move, int(side))
	if bool(preview.get("would_lose", false)):
		return 200000
	# 已有至少一警，且此著仍是同一目標安靜貼追。
	if chase_ref.warning_count >= 1 and bool(preview.get("same_pursuit", false)):
		return CHASE_AFTER_WARN_PENALTY
	# 此著才觸發第一警：輕罰，不強制放棄。
	if bool(preview.get("warned", false)) and int(preview.get("warning_count", 0)) == 1:
		return 40 if is_root else 20
	return 0
