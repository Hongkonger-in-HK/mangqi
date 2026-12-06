## 豆包 AI (~Elo 1100): 盲棋大師 — Minimax+AB depth4 + A*導卒 + 10級優先／開局分型。
## Spec: Docs/DOUBAO_AI_SPEC.md；研究: Docs/ref/doubao_master_research_2026-10-18.txt
## 舊四層「殺將即勝」已清除（归档 Docs/ref/doubao_priority_ai_OLD_2026-10-17.py）。
class_name MangqiDoubaoAi
extends RefCounted

## §4 BASE（不可擅自改）
const BASE_PIECE_VALUES := {
	MangqiPiece.Type.GENERAL: 100,
	MangqiPiece.Type.CHARIOT: 32,
	MangqiPiece.Type.HORSE: 24,
	MangqiPiece.Type.CANNON: 12,
	MangqiPiece.Type.ADVISOR: 8,
	MangqiPiece.Type.ELEPHANT: 5,
	MangqiPiece.Type.SOLDIER: 3,
}

## 相容舊別名
const BASE_VALUE := BASE_PIECE_VALUES

const _DX := [1, -1, 0, 0]
const _DY := [0, 0, 1, -1]

const DEFAULT_DEPTH := 4
const IDLE_PENALTY := 10
const CHARIOT_OPEN_BONUS := 15
const HORSE_MULTI_BONUS := 10
const SOLDIER_NEAR_GEN_BONUS := 40
const ADVISOR_NEAR_GEN_BONUS := 5
const ELEPHANT_NEAR_GEN_BONUS := 2
const ENEMY_SOLDIER_THREAT := 80
const CHARIOT_STICK_GEN_PEN := 35
const HORSE_STICK_CHARIOT_PEN := 20
const WEAK_INTO_MAJORS_PEN := 12

## 根節點優先級加權（高→低對應 §7 1–10）
const PRIO_WEIGHT := [0, 50000, 40000, 8000, 6000, 2500, 2000, 1500, 3500, 1200, 0]

var _rng: RandomNumberGenerator
var _search_depth: int = DEFAULT_DEPTH
var chase_ref: MangqiChaseDelay = null
var _budget_ms: int = 600
var _deadline_ms: int = 0
var _aborted: bool = false


func _init(rng: RandomNumberGenerator = null) -> void:
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()



## Optional half-legal (etc.) filter for shared entry; empty = unrestricted.
var restrict_to_legal: Array = []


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
	var validator := MangqiMoveValidator.new()
	var legal: Array = validator.get_legal_moves(board, side)
	legal = _clip_legal(legal)
	if legal.is_empty():
		return null
	legal = _filter_chase_third_loss(board, side, legal)
	if legal.is_empty():
		return null
	legal = MangqiAiEval.filter_sacrifice_moves(board, side, legal)
	if legal.is_empty():
		return null

	# §7 優先 1：卒可吃敵將 → 短路（削弱核心，非終局勝）
	var p1: MangqiMove = _find_prio1_soldier_eat_general(board, side, legal)
	if p1 != null:
		return MangqiAiEval.apply_sacrifice_gate(board, side, legal, p1)
	# §7 優先 2：敵卒下一步可吃本將 → 攔截／移將
	var p2: MangqiMove = _find_prio2_defend_vs_soldier(board, side, legal)
	if p2 != null:
		return MangqiAiEval.apply_sacrifice_gate(board, side, legal, p2)

	var depth: int = _adaptive_depth(board)
	_deadline_ms = Time.get_ticks_msec() + _budget_ms
	_aborted = false

	var opening: int = _classify_opening(board, side)
	legal = _sort_root_moves(board, side, legal, opening)

	var best_score: int = -1000000000
	var best: Array = []
	var alpha: int = -1000000
	var beta: int = 1000000
	var work: MangqiBoard = _perfect_clone(board)

	for m in legal:
		var score: int
		var prio_bonus: int = _root_priority_bonus(board, side, m, opening)
		if m.is_flip:
			var b_flip: MangqiBoard = board.clone()
			b_flip.apply_move(m)
			var ev: int = evaluate(_perfect_clone(b_flip))
			score = (ev if side == MangqiPiece.ColorSide.RED else -ev) + prio_bonus
		else:
			var undo: Dictionary = _make_search_move(work, m)
			var child: int = _negamax(work, depth - 1, -beta, -alpha, _opposite(side))
			score = -child + prio_bonus
			_undo_search_move(work, m, undo)

		if score > best_score:
			best_score = score
			best.clear()
			best.append(m)
		elif score == best_score:
			best.append(m)
		if score > alpha:
			alpha = score

	if best.is_empty():
		return MangqiAiEval.apply_sacrifice_gate(
			board, side, legal, legal[_rng.randi_range(0, legal.size() - 1)]
		)
	return MangqiAiEval.apply_sacrifice_gate(
		board, side, legal, best[_rng.randi_range(0, best.size() - 1)]
	)


## §6.1：預設 4；雙方明子合計 ≤8 升 5；主執行緒超預算暫降 3（由 _aborted 路徑處理 leaf）
func _adaptive_depth(board: MangqiBoard) -> int:
	var revealed: int = 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and p.is_on_board and p.is_revealed:
				revealed += 1
	var depth: int = _search_depth
	if depth < 1:
		depth = DEFAULT_DEPTH
	if revealed <= 8:
		depth = maxi(depth, 5)
	return depth


func _perfect_clone(board: MangqiBoard) -> MangqiBoard:
	var c: MangqiBoard = board.clone()
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = c.get_piece(x, y)
			if p != null and p.is_on_board:
				p.is_revealed = true
	return c


## 紅正黑負；吃將 alone 不給終局勝分（§3／§5）
func evaluate(board: MangqiBoard) -> int:
	var red_score: int = 0
	var black_score: int = 0
	var red_pieces: Array = []
	var black_pieces: Array = []
	var red_gen = null
	var black_gen = null

	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				continue
			if p.color == MangqiPiece.ColorSide.RED:
				red_pieces.append([x, y, p])
				if p.type == MangqiPiece.Type.GENERAL:
					red_gen = Vector2i(x, y)
			else:
				black_pieces.append([x, y, p])
				if p.type == MangqiPiece.Type.GENERAL:
					black_gen = Vector2i(x, y)

	# 全殲才勝；無將仍繼續算材料（不給 ±99999）
	if red_pieces.is_empty():
		return -99999
	if black_pieces.is_empty():
		return 99999

	red_score = _side_dynamic_score(board, red_pieces, red_gen, black_gen, MangqiPiece.ColorSide.RED)
	black_score = _side_dynamic_score(board, black_pieces, black_gen, red_gen, MangqiPiece.ColorSide.BLACK)

	var red_moves: int = _search_legal_count(board, MangqiPiece.ColorSide.RED)
	var black_moves: int = _search_legal_count(board, MangqiPiece.ColorSide.BLACK)
	if red_moves == 0:
		return -99999
	if black_moves == 0:
		return 99999

	return red_score - black_score


func _side_dynamic_score(
	board: MangqiBoard,
	pieces: Array,
	own_gen,
	enemy_gen,
	side: MangqiPiece.ColorSide
) -> int:
	var score: int = 0
	var opp: MangqiPiece.ColorSide = _opposite(side)
	for entry in pieces:
		var x: int = entry[0]
		var y: int = entry[1]
		var p: MangqiPiece = entry[2]
		var val: int = int(BASE_PIECE_VALUES[p.type])

		# 車開闊
		if p.type == MangqiPiece.Type.CHARIOT:
			if _empty_neighbor_count(board, x, y) >= 2:
				val += CHARIOT_OPEN_BONUS
			# 我車貼敵將 −35
			if enemy_gen != null:
				var d_cg: int = absi(x - enemy_gen.x) + absi(y - enemy_gen.y)
				if d_cg == 1:
					val -= CHARIOT_STICK_GEN_PEN

		# 馬多攻／貼敵車
		if p.type == MangqiPiece.Type.HORSE:
			if _attackable_enemy_count(board, x, y, p, opp) >= 2:
				val += HORSE_MULTI_BONUS
			for d in 4:
				var nx: int = x + _DX[d]
				var ny: int = y + _DY[d]
				if not board.is_in_bounds(nx, ny):
					continue
				var nb: MangqiPiece = board.get_piece(nx, ny)
				if nb != null and nb.is_on_board and nb.color == opp and nb.type == MangqiPiece.Type.CHARIOT:
					val -= HORSE_STICK_CHARIOT_PEN
					break

		# 卒距敵將 ≤3 → +40
		if p.type == MangqiPiece.Type.SOLDIER and enemy_gen != null:
			var ds: int = absi(x - enemy_gen.x) + absi(y - enemy_gen.y)
			if ds <= 3:
				val += SOLDIER_NEAR_GEN_BONUS

		# 士／象貼本將
		if own_gen != null:
			var dg: int = absi(x - own_gen.x) + absi(y - own_gen.y)
			if p.type == MangqiPiece.Type.ADVISOR and dg <= 2:
				val += ADVISOR_NEAR_GEN_BONUS
			if p.type == MangqiPiece.Type.ELEPHANT and dg <= 2:
				val += ELEPHANT_NEAR_GEN_BONUS

		# 弱子衝入敵主力包圍（鄰≥2 敵大子）
		if _is_weak(p.type) and _adjacent_enemy_majors(board, x, y, opp) >= 2:
			val -= WEAK_INTO_MAJORS_PEN

		score += val

	# 敵卒距本將 ≤2 → −80（對本方局面）
	if own_gen != null:
		for x2 in MangqiBoard.WIDTH:
			for y2 in MangqiBoard.HEIGHT:
				var ep: MangqiPiece = board.get_piece(x2, y2)
				if ep == null or not ep.is_on_board or ep.color != opp:
					continue
				if ep.type != MangqiPiece.Type.SOLDIER:
					continue
				var de: int = absi(x2 - own_gen.x) + absi(y2 - own_gen.y)
				if de <= 2:
					score -= ENEMY_SOLDIER_THREAT

	return score


func _is_weak(t: MangqiPiece.Type) -> bool:
	return (
		t == MangqiPiece.Type.ADVISOR
		or t == MangqiPiece.Type.ELEPHANT
		or t == MangqiPiece.Type.SOLDIER
		or t == MangqiPiece.Type.CANNON
	)


func _empty_neighbor_count(board: MangqiBoard, x: int, y: int) -> int:
	var n: int = 0
	for d in 4:
		var nx: int = x + _DX[d]
		var ny: int = y + _DY[d]
		if not board.is_in_bounds(nx, ny):
			continue
		var p: MangqiPiece = board.get_piece(nx, ny)
		if p == null or not p.is_on_board:
			n += 1
	return n


func _attackable_enemy_count(
	board: MangqiBoard, x: int, y: int, attacker: MangqiPiece, opp: MangqiPiece.ColorSide
) -> int:
	var n: int = 0
	for d in 4:
		var nx: int = x + _DX[d]
		var ny: int = y + _DY[d]
		if not board.is_in_bounds(nx, ny):
			continue
		var t: MangqiPiece = board.get_piece(nx, ny)
		if t == null or not t.is_on_board or t.color != opp:
			continue
		if MangqiCaptureRules.can_capture(attacker, t):
			n += 1
	return n


func _adjacent_enemy_majors(board: MangqiBoard, x: int, y: int, opp: MangqiPiece.ColorSide) -> int:
	var n: int = 0
	for d in 4:
		var nx: int = x + _DX[d]
		var ny: int = y + _DY[d]
		if not board.is_in_bounds(nx, ny):
			continue
		var t: MangqiPiece = board.get_piece(nx, ny)
		if t == null or not t.is_on_board or t.color != opp:
			continue
		if (
			t.type == MangqiPiece.Type.GENERAL
			or t.type == MangqiPiece.Type.CHARIOT
			or t.type == MangqiPiece.Type.HORSE
		):
			n += 1
	return n


func _opposite(side: MangqiPiece.ColorSide) -> MangqiPiece.ColorSide:
	return (
		MangqiPiece.ColorSide.BLACK
		if side == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)


func _search_legal_moves(board: MangqiBoard, color: MangqiPiece.ColorSide) -> Array:
	var moves: Array = []
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or p.color != color:
				continue
			for d in 4:
				var nx: int = x + _DX[d]
				var ny: int = y + _DY[d]
				if not board.is_in_bounds(nx, ny):
					continue
				var target: MangqiPiece = board.get_piece(nx, ny)
				if target == null or not target.is_on_board:
					moves.append(MangqiMove.new(x, y, nx, ny, false, false))
				elif target.color != color and MangqiCaptureRules.can_capture(p, target):
					moves.append(MangqiMove.new(x, y, nx, ny, false, true))
	return moves


func _search_legal_count(board: MangqiBoard, color: MangqiPiece.ColorSide) -> int:
	return _search_legal_moves(board, color).size()


func _negamax(
	board: MangqiBoard,
	depth: int,
	alpha: int,
	beta: int,
	current_color: MangqiPiece.ColorSide
) -> int:
	if Time.get_ticks_msec() >= _deadline_ms:
		_aborted = true
		var ev_a: int = evaluate(board)
		return ev_a if current_color == MangqiPiece.ColorSide.RED else -ev_a

	var legal_moves: Array = _search_legal_moves(board, current_color)
	if depth == 0 or legal_moves.is_empty():
		var ev: int = evaluate(board)
		return ev if current_color == MangqiPiece.ColorSide.RED else -ev

	legal_moves = _sort_moves_mvv_lva(board, legal_moves)
	var max_eval: int = -1000000000
	for move in legal_moves:
		var undo: Dictionary = _make_search_move(board, move)
		var score: int = _negamax(board, depth - 1, -beta, -alpha, _opposite(current_color))
		score = -score
		_undo_search_move(board, move, undo)
		if score > max_eval:
			max_eval = score
		if score > alpha:
			alpha = score
		if alpha >= beta:
			break
	return max_eval


func _score_mvv_lva(board: MangqiBoard, move: MangqiMove) -> int:
	if move.is_flip:
		return 0
	var attacker: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	var victim: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	if victim != null and victim.is_on_board and attacker != null:
		return int(BASE_PIECE_VALUES[victim.type]) * 10 - int(BASE_PIECE_VALUES[attacker.type])
	return 0


func _sort_moves_mvv_lva(board: MangqiBoard, moves: Array) -> Array:
	var copy: Array = moves.duplicate()
	copy.sort_custom(func(a: MangqiMove, b: MangqiMove) -> bool:
		return _score_mvv_lva(board, a) > _score_mvv_lva(board, b)
	)
	return copy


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


## §6.2 A*：導殺王卒下一步空格（曼哈頓；避敵明車／明馬鄰格）
## 回傳 Vector2i 下一步，或 null
func astar_soldier_next_step(
	board: MangqiBoard, from_x: int, from_y: int, goal: Vector2i, side: MangqiPiece.ColorSide
):
	if from_x == goal.x and from_y == goal.y:
		return null
	var opp: MangqiPiece.ColorSide = _opposite(side)
	var danger: Dictionary = {}
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or p.color != opp or not p.is_revealed:
				continue
			if p.type != MangqiPiece.Type.CHARIOT and p.type != MangqiPiece.Type.HORSE:
				continue
			for d in 4:
				var nx: int = x + _DX[d]
				var ny: int = y + _DY[d]
				if board.is_in_bounds(nx, ny):
					danger["%d,%d" % [nx, ny]] = true

	# 簡化 A*：open 以 f=g+h 排序；只走空格；禁止入 danger（除非是 goal）
	var open: Array = []  # [f, g, x, y, parent_key]
	var came: Dictionary = {}
	var g_score: Dictionary = {}
	var start_k := "%d,%d" % [from_x, from_y]
	g_score[start_k] = 0
	var h0: int = absi(from_x - goal.x) + absi(from_y - goal.y)
	open.append([h0, 0, from_x, from_y, ""])
	var closed: Dictionary = {}
	var found_key := ""
	var guard: int = 0
	while not open.is_empty() and guard < 200:
		guard += 1
		open.sort_custom(func(a, b) -> bool: return int(a[0]) < int(b[0]))
		var cur = open.pop_front()
		var cx: int = int(cur[2])
		var cy: int = int(cur[3])
		var ck := "%d,%d" % [cx, cy]
		if closed.has(ck):
			continue
		closed[ck] = true
		if cx == goal.x and cy == goal.y:
			found_key = ck
			came[ck] = str(cur[4])
			break
		came[ck] = str(cur[4])
		var cg: int = int(g_score.get(ck, 9999))
		for d in 4:
			var nx2: int = cx + _DX[d]
			var ny2: int = cy + _DY[d]
			if not board.is_in_bounds(nx2, ny2):
				continue
			var nk := "%d,%d" % [nx2, ny2]
			if closed.has(nk):
				continue
			# 目標格可「抵達」（即便有敵將）；中途只能空格
			var is_goal: bool = nx2 == goal.x and ny2 == goal.y
			if not is_goal:
				var cell: MangqiPiece = board.get_piece(nx2, ny2)
				if cell != null and cell.is_on_board:
					continue
				if danger.has(nk):
					continue
			var ng: int = cg + 1
			if g_score.has(nk) and int(g_score[nk]) <= ng:
				continue
			g_score[nk] = ng
			var nh: int = absi(nx2 - goal.x) + absi(ny2 - goal.y)
			open.append([ng + nh, ng, nx2, ny2, ck])

	if found_key == "" and g_score.has("%d,%d" % [goal.x, goal.y]):
		found_key = "%d,%d" % [goal.x, goal.y]

	# 若找不到抵達 goal 的完整路，選 open/closed 中離 goal 最近且有路徑的格回溯第一步
	if found_key == "":
		var best_k := ""
		var best_h: int = 9999
		for k in g_score.keys():
			if k == start_k:
				continue
			var parts: PackedStringArray = str(k).split(",")
			if parts.size() != 2:
				continue
			var px: int = int(parts[0])
			var py: int = int(parts[1])
			var hh: int = absi(px - goal.x) + absi(py - goal.y)
			if hh < best_h:
				best_h = hh
				best_k = k
		found_key = best_k
	if found_key == "":
		return null

	# 回溯到 start 的下一格
	var path_key: String = found_key
	var guard2: int = 0
	while came.has(path_key) and str(came[path_key]) != "" and str(came[path_key]) != start_k and guard2 < 64:
		guard2 += 1
		path_key = str(came[path_key])
	if not came.has(path_key):
		# path_key 本身即第一步
		var pp: PackedStringArray = path_key.split(",")
		if pp.size() == 2 and path_key != start_k:
			return Vector2i(int(pp[0]), int(pp[1]))
		return null
	# 若 came[path_key]==start 或 path_key 是直接子
	if str(came.get(path_key, "")) == start_k or path_key != start_k:
		var step_k: String = path_key
		# 若 found 的 parent 鏈中 start 的直接子
		var cur_k: String = found_key
		var prev: String = found_key
		var g3: int = 0
		while came.has(cur_k) and str(came[cur_k]) != "" and g3 < 64:
			g3 += 1
			if str(came[cur_k]) == start_k:
				prev = cur_k
				break
			cur_k = str(came[cur_k])
			prev = cur_k
		step_k = prev
		var sp: PackedStringArray = step_k.split(",")
		if sp.size() == 2 and step_k != start_k:
			return Vector2i(int(sp[0]), int(sp[1]))
	return null


## §8 開局分型：0=無／1=A／2=B／3=C／4=D
func _classify_opening(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var dark: int = 0
	var total: int = 0
	var own_gen = null
	var enemy_gen = null
	var chariot_open: int = 0
	var horse_open: int = 0
	var soldier_near: bool = false
	var majors_blocked: int = 0
	var majors_total: int = 0
	var guard_near: int = 0
	var opp: MangqiPiece.ColorSide = _opposite(side)

	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				continue
			total += 1
			if not p.is_revealed:
				dark += 1
			if p.color == side and p.type == MangqiPiece.Type.GENERAL:
				own_gen = Vector2i(x, y)
			if p.color == opp and p.type == MangqiPiece.Type.GENERAL:
				enemy_gen = Vector2i(x, y)

	# 開局分型主要在暗子仍多或前段
	if dark < 8 and total < 20:
		# 仍可分類但權重較低；繼續
		pass

	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p2: MangqiPiece = board.get_piece(x, y)
			if p2 == null or not p2.is_on_board or p2.color != side or not p2.is_revealed:
				continue
			if p2.type == MangqiPiece.Type.CHARIOT or p2.type == MangqiPiece.Type.HORSE:
				majors_total += 1
				var empt: int = _empty_neighbor_count(board, x, y)
				var mob: int = _attackable_enemy_count(board, x, y, p2, opp) + empt
				if p2.type == MangqiPiece.Type.CHARIOT and empt >= 2:
					chariot_open += 1
				if p2.type == MangqiPiece.Type.HORSE and empt >= 1:
					horse_open += 1
				if mob <= 1:
					majors_blocked += 1
			if p2.type == MangqiPiece.Type.SOLDIER and enemy_gen != null:
				if absi(x - enemy_gen.x) + absi(y - enemy_gen.y) <= 4:
					soldier_near = true
			if own_gen != null and (p2.type == MangqiPiece.Type.ADVISOR or p2.type == MangqiPiece.Type.ELEPHANT):
				if absi(x - own_gen.x) + absi(y - own_gen.y) <= 2:
					guard_near += 1

	# 敵卒逼近
	var enemy_sold_near := false
	if own_gen != null:
		for x3 in MangqiBoard.WIDTH:
			for y3 in MangqiBoard.HEIGHT:
				var ep: MangqiPiece = board.get_piece(x3, y3)
				if ep == null or not ep.is_on_board or ep.color != opp:
					continue
				if ep.type == MangqiPiece.Type.SOLDIER:
					if absi(x3 - own_gen.x) + absi(y3 - own_gen.y) <= 3:
						enemy_sold_near = true

	# C 優先（卒近敵將）
	if soldier_near:
		return 3
	# B 本將防禦弱
	if own_gen != null and (guard_near == 0 or enemy_sold_near):
		return 2
	# D 大子受擠
	if majors_total > 0 and majors_blocked >= majors_total:
		return 4
	# A 車馬開闊
	if chariot_open + horse_open >= 1:
		return 1
	return 0


func _root_priority_bonus(
	board: MangqiBoard, side: MangqiPiece.ColorSide, move: MangqiMove, opening: int
) -> int:
	if move.is_flip:
		# 開局鼓勵翻；禁止永不翻
		return 500
	var prio: int = _detect_priority(board, side, move)
	var bonus: int = 0
	if prio >= 1 and prio <= 9:
		bonus += int(PRIO_WEIGHT[prio])
	elif prio == 10:
		bonus -= IDLE_PENALTY

	# 開局分型偏置
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover == null:
		return bonus
	match opening:
		1:  # A 出車獵馬炮；派卒
			if mover.type == MangqiPiece.Type.CHARIOT and move.is_capture:
				bonus += 800
			if mover.type == MangqiPiece.Type.SOLDIER and not move.is_capture:
				bonus += 400
		2:  # B 士象護衛
			if mover.type == MangqiPiece.Type.ADVISOR or mover.type == MangqiPiece.Type.ELEPHANT:
				bonus += 700
			if mover.type == MangqiPiece.Type.GENERAL and not move.is_capture:
				bonus += 300
		3:  # C 推卒
			if mover.type == MangqiPiece.Type.SOLDIER:
				bonus += 900
			if mover.type == MangqiPiece.Type.CHARIOT or mover.type == MangqiPiece.Type.HORSE:
				bonus += 400
		4:  # D 騰空
			if (
				mover.type == MangqiPiece.Type.SOLDIER
				or mover.type == MangqiPiece.Type.ADVISOR
				or mover.type == MangqiPiece.Type.ELEPHANT
				or mover.type == MangqiPiece.Type.CANNON
			):
				bonus += 600
	return bonus


func _detect_priority(board: MangqiBoard, side: MangqiPiece.ColorSide, move: MangqiMove) -> int:
	if move.is_flip:
		return 0
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	var target: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	if mover == null:
		return 10
	var opp: MangqiPiece.ColorSide = _opposite(side)
	var safe: bool = not MangqiAiEval.gives_free_capture(board, move, side)

	# 1 卒吃敵將
	if (
		move.is_capture
		and mover.type == MangqiPiece.Type.SOLDIER
		and target != null
		and target.type == MangqiPiece.Type.GENERAL
	):
		return 1

	# 2 攔截威脅本將之敵卒／移將
	var my_gen = _find_general(board, side)
	if my_gen != null:
		var danger = _find_threatening_soldier(board, side, my_gen)
		if danger != null:
			if move.is_capture and move.to_x == int(danger.x) and move.to_y == int(danger.y):
				return 2
			if mover.type == MangqiPiece.Type.GENERAL and not move.is_capture:
				return 2

	# 3 車安全吃馬／炮
	if (
		safe
		and move.is_capture
		and mover.type == MangqiPiece.Type.CHARIOT
		and target != null
		and (target.type == MangqiPiece.Type.HORSE or target.type == MangqiPiece.Type.CANNON)
	):
		return 3

	# 4 馬安全吃炮／士
	if (
		safe
		and move.is_capture
		and mover.type == MangqiPiece.Type.HORSE
		and target != null
		and (target.type == MangqiPiece.Type.CANNON or target.type == MangqiPiece.Type.ADVISOR)
	):
		return 4

	# 5 車移開闊
	if mover.type == MangqiPiece.Type.CHARIOT and not move.is_capture:
		var sim: MangqiBoard = board.clone()
		sim.apply_move(move)
		if _empty_neighbor_count(sim, move.to_x, move.to_y) >= 2:
			return 5

	# 6 馬移多攻
	if mover.type == MangqiPiece.Type.HORSE and not move.is_capture:
		var sim2: MangqiBoard = board.clone()
		sim2.apply_move(move)
		var landed: MangqiPiece = sim2.get_piece(move.to_x, move.to_y)
		if landed != null and _attackable_enemy_count(sim2, move.to_x, move.to_y, landed, opp) >= 2:
			return 6

	# 7 士象護衛圈
	if (
		(mover.type == MangqiPiece.Type.ADVISOR or mover.type == MangqiPiece.Type.ELEPHANT)
		and my_gen != null
	):
		var before: int = absi(move.from_x - my_gen.x) + absi(move.from_y - my_gen.y)
		var after: int = absi(move.to_x - my_gen.x) + absi(move.to_y - my_gen.y)
		if after <= 2 and after < before:
			return 7

	# 8 A* 殺王卒
	if mover.type == MangqiPiece.Type.SOLDIER and not move.is_capture:
		var eg = _find_general(board, opp)
		if eg != null:
			var nxt = astar_soldier_next_step(board, move.from_x, move.from_y, eg, side)
			if nxt != null and nxt.x == move.to_x and nxt.y == move.to_y:
				return 8
			# 靠近敵將也算
			var db: int = absi(move.from_x - eg.x) + absi(move.from_y - eg.y)
			var da: int = absi(move.to_x - eg.x) + absi(move.to_y - eg.y)
			if da < db and da <= 4:
				return 8

	# 9 炮防禦
	if mover.type == MangqiPiece.Type.CANNON and my_gen != null:
		var after_c: int = absi(move.to_x - my_gen.x) + absi(move.to_y - my_gen.y)
		if after_c <= 2:
			return 9

	# 10 閒走／懲罰
	if not move.is_capture and not safe:
		return 10
	if not move.is_capture:
		return 10
	return 0


func _sort_root_moves(board: MangqiBoard, side: MangqiPiece.ColorSide, moves: Array, opening: int) -> Array:
	var copy: Array = moves.duplicate()
	copy.sort_custom(func(a: MangqiMove, b: MangqiMove) -> bool:
		var sa: int = _root_priority_bonus(board, side, a, opening) + _score_mvv_lva(board, a)
		var sb: int = _root_priority_bonus(board, side, b, opening) + _score_mvv_lva(board, b)
		return sa > sb
	)
	return copy


func _find_general(board: MangqiBoard, side: MangqiPiece.ColorSide):
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and p.is_on_board and p.color == side and p.type == MangqiPiece.Type.GENERAL:
				return Vector2i(x, y)
	return null


func _find_threatening_soldier(board: MangqiBoard, side: MangqiPiece.ColorSide, my_gen: Vector2i):
	var opp: MangqiPiece.ColorSide = _opposite(side)
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or p.color != opp:
				continue
			if p.type != MangqiPiece.Type.SOLDIER:
				continue
			if absi(x - my_gen.x) + absi(y - my_gen.y) == 1:
				return Vector2i(x, y)
	return null


func _find_prio1_soldier_eat_general(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var opp: MangqiPiece.ColorSide = _opposite(side)
	var eg = _find_general(board, opp)
	if eg == null:
		return null
	for m in legal:
		if m.is_flip or not m.is_capture:
			continue
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if mover == null or mover.type != MangqiPiece.Type.SOLDIER:
			continue
		if m.to_x == eg.x and m.to_y == eg.y:
			return m
	return null


func _find_prio2_defend_vs_soldier(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var my_gen = _find_general(board, side)
	if my_gen == null:
		return null
	var danger = _find_threatening_soldier(board, side, my_gen)
	if danger == null:
		return null
	# 最便宜殺手
	var best: MangqiMove = null
	var best_cost: int = 999999
	for m in legal:
		if m.is_flip or not m.is_capture:
			continue
		if m.to_x != danger.x or m.to_y != danger.y:
			continue
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if mover == null:
			continue
		# 將不能吃卒
		if mover.type == MangqiPiece.Type.GENERAL:
			continue
		var cost: int = int(BASE_PIECE_VALUES[mover.type])
		if cost < best_cost:
			best_cost = cost
			best = m
	if best != null:
		return best
	# 移將逃
	for m2 in legal:
		if m2.is_flip or m2.is_capture:
			continue
		var mover2: MangqiPiece = board.get_piece(m2.from_x, m2.from_y)
		if mover2 == null or mover2.type != MangqiPiece.Type.GENERAL:
			continue
		# 逃離鄰卒
		if absi(m2.to_x - danger.x) + absi(m2.to_y - danger.y) > 1:
			return m2
	# 任何將的空移
	for m3 in legal:
		if m3.is_flip:
			continue
		var mover3: MangqiPiece = board.get_piece(m3.from_x, m3.from_y)
		if mover3 != null and mover3.type == MangqiPiece.Type.GENERAL and not m3.is_capture:
			return m3
	return null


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
