## Grok AI (~Elo 1600): 本家最強步法政策 — 硬過濾 + G1–G11 優先級腳本。
## Docs/GROK_AI_SPEC.md；步法來源 Docs/STRONGEST_MOVES_BLIND_KING.md §6／§7。
## 可薄包 Sai 靜態輔助（禁送子／無謂長追），但獨立 class；勿改 sai_ai 預設路徑。
## 炮無跳；本家等級 將＞車＞馬＞炮＞士＞象＞卒。
class_name MangqiGrokAi
extends RefCounted

## §4.1 本家子力權重（序不可亂）
const VALUE := {
	MangqiPiece.Type.GENERAL: 900,
	MangqiPiece.Type.CHARIOT: 950,
	MangqiPiece.Type.HORSE: 520,
	MangqiPiece.Type.CANNON: 280,
	MangqiPiece.Type.ADVISOR: 200,
	MangqiPiece.Type.ELEPHANT: 160,
	MangqiPiece.Type.SOLDIER: 140,
}
const SOLDIER_VS_GEN_BONUS := 60
const MUST_BREAK_STREAK := 14

const _DX := [0, 0, -1, 1]
const _DY := [-1, 1, 0, 0]

var _rng: RandomNumberGenerator
var chase_ref: MangqiChaseDelay = null

func _init(rng: RandomNumberGenerator = null) -> void:
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()


func choose_move(board: MangqiBoard, side: MangqiPiece.ColorSide, chase: MangqiChaseDelay = null) -> MangqiMove:
	chase_ref = chase
	var validator := MangqiMoveValidator.new()
	var legal: Array = validator.get_legal_moves(board, side)
	if legal.is_empty():
		return null

	# §4.2 硬過濾（有替代才丟）
	legal = _filter_hard(board, side, legal)
	if legal.is_empty():
		return null
	legal = MangqiAiEval.filter_sacrifice_moves(board, side, legal)
	if legal.is_empty():
		return null

	# G1–G11：取第一個非空；觸第三警則跳過
	var tiers: Array = [
		_g1_gen_flee_adj_soldier(board, side, legal),
		_g2_safe_escape_key(board, side, legal),
		_g3_safe_capture_best(board, side, legal),
		_g4_block_soldier_to_gen(board, side, legal),
		_g5_soldier_pressure_opp_gen(board, side, legal),
		_g6_2v1_squeeze(board, side, legal),
		_g7_key_trio_adj_flip(board, side, legal),
		_g8_improve_mobility(board, side, legal),
		_g9_informed_flip(board, side, legal),
		_g10_endgame_force(board, side, legal),
	]
	for cand in tiers:
		if cand == null:
			continue
		if _chase_would_lose(board, cand, side) and not cand.is_capture:
			continue
		return MangqiAiEval.apply_sacrifice_gate(board, side, legal, cand)

	return MangqiAiEval.apply_sacrifice_gate(board, side, legal, _g11_fallback(board, side, legal))


# ---------------------------------------------------------------------------
# §4.2 硬過濾
# ---------------------------------------------------------------------------

func _filter_hard(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> Array:
	var out: Array = legal
	# 禁送子（Grok policy：對齊 Sai §8.8 靜態過濾）
	out = MangqiSaiAi.filter_immediate_hang_moves(board, side, out)
	# 長捉第三警：禁安靜續追
	out = _filter_chase_third_loss(board, side, out)
	# warning≥1：禁延長同段安靜追（立刻可吃除外）
	out = _filter_chase_no_extend_when_warned(board, side, out)
	# 大子無謂長追（Grok policy：薄包 Sai §8.6 靜態）
	out = MangqiSaiAi.filter_outrank_futile_quiet_chase(board, side, out)
	# streak≥14：禁安靜續追（立刻可吃除外）
	out = _filter_streak14(board, side, out)
	return out


func _filter_chase_third_loss(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> Array:
	if chase_ref == null:
		return legal
	var kept: Array = []
	var filtered_any := false
	for m in legal:
		if m == null:
			continue
		# 第三警：禁安靜續追；立刻可吃除外
		if (not m.is_capture) and _chase_would_lose(board, m, side):
			filtered_any = true
			continue
		kept.append(m)
	if kept.is_empty():
		return legal
	if filtered_any:
		return kept
	return legal


func _filter_chase_no_extend_when_warned(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> Array:
	if chase_ref == null:
		return legal
	if chase_ref.warning_count < 1:
		return legal
	if chase_ref.current_pursuit_side != int(side):
		return legal
	var kept: Array = []
	var filtered_any := false
	for m in legal:
		if m == null:
			continue
		if m.is_capture:
			kept.append(m)
			continue
		if m.is_flip:
			kept.append(m)
			continue
		if _move_extends_same_chase(board, m, side):
			filtered_any = true
			continue
		kept.append(m)
	if kept.is_empty():
		return legal
	if filtered_any:
		return kept
	return legal


func _filter_streak14(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> Array:
	if chase_ref == null:
		return legal
	if chase_ref.current_pursuit_side != int(side):
		return legal
	if chase_ref.pursuit_streak < MUST_BREAK_STREAK:
		return legal
	var kept: Array = []
	var filtered_any := false
	for m in legal:
		if m == null:
			continue
		if m.is_capture or m.is_flip:
			kept.append(m)
			continue
		if _move_extends_same_chase(board, m, side):
			filtered_any = true
			continue
		kept.append(m)
	if kept.is_empty():
		return legal
	if filtered_any:
		return kept
	return legal


func _move_extends_same_chase(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if move == null or move.is_flip or move.is_capture:
		return false
	if chase_ref == null:
		return _lands_adj_enemy(board, move, side)
	if chase_ref.current_pursuit_side != int(side):
		return false
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover == null:
		return false
	if chase_ref.current_pursuit_chaser_id >= 0 and mover.id != chase_ref.current_pursuit_chaser_id:
		return false
	return _lands_adj_enemy(board, move, side)


func _lands_adj_enemy(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	var opp := _opp(side)
	for d in 4:
		var nx: int = move.to_x + _DX[d]
		var ny: int = move.to_y + _DY[d]
		if not board.is_in_bounds(nx, ny):
			continue
		var p: MangqiPiece = board.get_piece(nx, ny)
		if p != null and p.is_on_board and p.is_revealed and p.color == opp:
			return true
	return false


func _chase_would_lose(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if chase_ref == null or move == null:
		return false
	var p: Dictionary = chase_ref.preview_observe(board, move, int(side))
	return bool(p.get("would_lose", false))


# ---------------------------------------------------------------------------
# G1–G11
# ---------------------------------------------------------------------------

## G1：己明將被鄰明卒威脅 → 他子安全吃該卒，否則走將；禁無關翻
func _g1_gen_flee_adj_soldier(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var my_g = _find_revealed(board, side, MangqiPiece.Type.GENERAL)
	if my_g == null:
		return null
	var gx: int = my_g[0]
	var gy: int = my_g[1]
	var danger = null  # [zx, zy]
	for entry in _side_revealed(board, _opp(side), MangqiPiece.Type.SOLDIER):
		if absi(entry[0] - gx) + absi(entry[1] - gy) == 1:
			danger = entry
			break
	if danger == null:
		return null
	var dx: int = danger[0]
	var dy: int = danger[1]
	# 他子安全吃該卒
	var best_cap: MangqiMove = null
	var best_cost: int = 99999
	for m in legal:
		if m == null or not m.is_capture:
			continue
		if m.to_x != dx or m.to_y != dy:
			continue
		if m.from_x == gx and m.from_y == gy:
			continue  # 將不可吃卒；即使規則擋也跳過
		if MangqiAiEval.gives_free_capture(board, m, side):
			if not MangqiSaiAi.is_sai88_mutual_or_escape_exempt(board, m, side):
				continue
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		var cost: int = _piece_value(mover.type, board, side) if mover != null else 999
		if cost < best_cost:
			best_cost = cost
			best_cap = m
	if best_cap != null:
		return best_cap
	# 走將至安全格
	var best_flee: MangqiMove = null
	for m2 in legal:
		if m2 == null or m2.is_flip or m2.is_capture:
			continue
		if m2.from_x != gx or m2.from_y != gy:
			continue
		if MangqiAiEval.gives_free_capture(board, m2, side):
			continue
		# 落地後不鄰敵卒
		var still_adj := false
		for entry2 in _side_revealed(board, _opp(side), MangqiPiece.Type.SOLDIER):
			if absi(entry2[0] - m2.to_x) + absi(entry2[1] - m2.to_y) == 1:
				still_adj = true
				break
		if still_adj:
			continue
		best_flee = m2
		break
	if best_flee != null:
		return best_flee
	# 不得已：任意將逃（豁免送子）
	for m3 in legal:
		if m3 != null and not m3.is_flip and m3.from_x == gx and m3.from_y == gy:
			return m3
	return null


## G2：將／車被掛且有安全逃 → 先逃
func _g2_safe_escape_key(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	for ptype in [MangqiPiece.Type.GENERAL, MangqiPiece.Type.CHARIOT]:
		for entry in _side_revealed(board, side, ptype):
			var x: int = entry[0]
			var y: int = entry[1]
			if not MangqiAiEval.is_under_attack(board, x, y, side):
				continue
			for m in legal:
				if m == null or m.is_flip:
					continue
				if m.from_x != x or m.from_y != y:
					continue
				if MangqiAiEval.gives_free_capture(board, m, side):
					continue
				return m
	return null


## G3：淨賺≥0 且落地不送的最大吃
func _g3_safe_capture_best(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var best: MangqiMove = null
	var best_net: int = -1
	for m in legal:
		if m == null or m.is_flip or not m.is_capture:
			continue
		if MangqiAiEval.gives_free_capture(board, m, side):
			continue
		var net: int = _capture_net(board, m, side)
		if net < 0:
			continue
		if net > best_net:
			best_net = net
			best = m
	return best


## G4：擋／吃逼近己將之敵兵
func _g4_block_soldier_to_gen(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var my_g = _find_revealed(board, side, MangqiPiece.Type.GENERAL)
	if my_g == null:
		return null
	var gx: int = my_g[0]
	var gy: int = my_g[1]
	var approaching: Array = []
	for entry in _side_revealed(board, _opp(side), MangqiPiece.Type.SOLDIER):
		var dist: int = absi(entry[0] - gx) + absi(entry[1] - gy)
		if dist >= 2 and dist <= 3:
			approaching.append(entry)
	if approaching.is_empty():
		return null
	# 優先吃逼近兵
	for m in legal:
		if m == null or not m.is_capture:
			continue
		if MangqiAiEval.gives_free_capture(board, m, side):
			continue
		var t: MangqiPiece = board.get_piece(m.to_x, m.to_y)
		if t == null or t.type != MangqiPiece.Type.SOLDIER:
			continue
		for a in approaching:
			if a[0] == m.to_x and a[1] == m.to_y:
				return m
	# 走到將與兵之間空格（簡單擋路）
	for a2 in approaching:
		var mid_cells: Array = _cells_between(gx, gy, a2[0], a2[1])
		for m2 in legal:
			if m2 == null or m2.is_flip or m2.is_capture:
				continue
			if MangqiAiEval.gives_free_capture(board, m2, side):
				continue
			for c in mid_cells:
				if m2.to_x == c.x and m2.to_y == c.y:
					return m2
	return null


## G5：敵將在 → 己兵安全推進／形成鄰威脅；勿單兵貼至觸警
func _g5_soldier_pressure_opp_gen(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var eg = _find_revealed(board, _opp(side), MangqiPiece.Type.GENERAL)
	if eg == null:
		return null
	var egx: int = eg[0]
	var egy: int = eg[1]
	# 已鄰則可吃將（兵吃將）
	for m in legal:
		if m == null or not m.is_capture:
			continue
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if mover == null or mover.type != MangqiPiece.Type.SOLDIER:
			continue
		var t: MangqiPiece = board.get_piece(m.to_x, m.to_y)
		if t != null and t.type == MangqiPiece.Type.GENERAL:
			if not MangqiAiEval.gives_free_capture(board, m, side):
				return m
	# 安全縮距（不延長觸警安靜追）
	var best: MangqiMove = null
	var best_dist: int = 999
	for m2 in legal:
		if m2 == null or m2.is_flip or m2.is_capture:
			continue
		var mv: MangqiPiece = board.get_piece(m2.from_x, m2.from_y)
		if mv == null or mv.type != MangqiPiece.Type.SOLDIER:
			continue
		if MangqiAiEval.gives_free_capture(board, m2, side):
			continue
		if chase_ref != null and chase_ref.warning_count >= 1 and _move_extends_same_chase(board, m2, side):
			continue
		var old_d: int = absi(m2.from_x - egx) + absi(m2.from_y - egy)
		var new_d: int = absi(m2.to_x - egx) + absi(m2.to_y - egy)
		if new_d < old_d and new_d < best_dist and new_d >= 1:
			best_dist = new_d
			best = m2
	return best


## G6：己≥2 vs 敵恰1 且可吃 → 堵逃／安全吃
func _g6_2v1_squeeze(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	# Grok policy：薄包 Sai 2v1 判定；再自選安全吃／堵逃
	if not MangqiSaiAi.is_squeeze_2v1_outrank(board, side):
		# 簡化：數雙方明子
		var own_n := _count_revealed(board, side)
		var opp_n := _count_revealed(board, _opp(side))
		if not (own_n >= 2 and opp_n == 1):
			return null
	# 安全吃唯一敵
	var best: MangqiMove = null
	var best_net: int = -1
	for m in legal:
		if m == null or not m.is_capture:
			continue
		if MangqiAiEval.gives_free_capture(board, m, side):
			continue
		var net: int = _capture_net(board, m, side)
		if net > best_net:
			best_net = net
			best = m
	if best != null:
		return best
	# 安靜堵逃格
	var prey = _sole_revealed_enemy(board, side)
	if prey == null:
		return null
	var escapes: Array = []
	for d in 4:
		var nx: int = prey[0] + _DX[d]
		var ny: int = prey[1] + _DY[d]
		if not board.is_in_bounds(nx, ny):
			continue
		var cell: MangqiPiece = board.get_piece(nx, ny)
		if cell == null or not cell.is_on_board:
			escapes.append(Vector2i(nx, ny))
	for m2 in legal:
		if m2 == null or m2.is_flip or m2.is_capture:
			continue
		if MangqiAiEval.gives_free_capture(board, m2, side):
			continue
		for e in escapes:
			if m2.to_x == e.x and m2.to_y == e.y:
				return m2
	return null


## G7：己將＋車相關已明≥2 → 節奏翻車旁低於車之暗子
func _g7_key_trio_adj_flip(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var key_n := 0
	var chariots: Array = []
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed or p.color != side:
				continue
			if p.type == MangqiPiece.Type.GENERAL or p.type == MangqiPiece.Type.CHARIOT or p.type == MangqiPiece.Type.HORSE:
				key_n += 1
			if p.type == MangqiPiece.Type.CHARIOT:
				chariots.append(Vector2i(x, y))
	if key_n < 2 or chariots.is_empty():
		return null
	var cands: Array = []
	for m in legal:
		if m == null or not m.is_flip:
			continue
		for c in chariots:
			if absi(m.from_x - c.x) + absi(m.from_y - c.y) == 1:
				cands.append(m)
				break
	if cands.is_empty():
		return null
	return cands[0]


## G8：開活路、解撞牆、子互保的安靜安全走
func _g8_improve_mobility(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var best: MangqiMove = null
	var best_score: int = -99999
	for m in legal:
		if m == null or m.is_flip or m.is_capture:
			continue
		if MangqiAiEval.gives_free_capture(board, m, side):
			continue
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if mover == null:
			continue
		var score: int = 0
		# 偏好大子開路
		if mover.type == MangqiPiece.Type.CHARIOT or mover.type == MangqiPiece.Type.HORSE:
			score += 30
		elif mover.type == MangqiPiece.Type.GENERAL:
			score += 10
		# 落地後鄰居空格數（動線）
		var free_n := 0
		for d in 4:
			var nx: int = m.to_x + _DX[d]
			var ny: int = m.to_y + _DY[d]
			if not board.is_in_bounds(nx, ny):
				continue
			var cell: MangqiPiece = board.get_piece(nx, ny)
			if cell == null or not cell.is_on_board:
				free_n += 1
			elif cell.is_revealed and cell.color == side:
				score += 8  # 互保
		score += free_n * 5
		# 離開邊角撞牆
		if _is_edge(m.from_x, m.from_y) and not _is_edge(m.to_x, m.to_y):
			score += 12
		if score > best_score:
			best_score = score
			best = m
	if best_score <= 0:
		return null
	return best


## G9：有理由翻（刪炮線）
func _g9_informed_flip(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var flips: Array = []
	for m in legal:
		if m != null and m.is_flip:
			flips.append(m)
	if flips.is_empty():
		return null
	var leading: bool = _material_lead(board, side) > 80
	var trailing: bool = _material_lead(board, side) < -120
	var scored: Array = []  # [-score, move]
	for m in flips:
		var s: int = _flip_reason_score(board, side, m.from_x, m.from_y, leading, trailing)
		if s <= 0 and not trailing:
			continue
		scored.append([-s, m])
	if scored.is_empty():
		# 劣勢才允許低分險翻
		if trailing:
			return flips[_rng.randi_range(0, flips.size() - 1)]
		return null
	scored.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	return scored[0][1]


## G10：領先／暗少 → 提高安全吃、少空翻
func _g10_endgame_force(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var dark: int = MangqiAiEval.count_dark(board)
	var lead: int = _material_lead(board, side)
	var own_n := _count_revealed(board, side)
	var opp_n := _count_revealed(board, _opp(side))
	var endgame := dark <= 6 or lead > 100 or (own_n > opp_n + 1)
	if not endgame:
		return null
	# 任意安全吃（含淨賺可略負若敵將已死收官）
	var best: MangqiMove = null
	var best_net: int = -9999
	for m in legal:
		if m == null or m.is_flip or not m.is_capture:
			continue
		if MangqiAiEval.gives_free_capture(board, m, side):
			continue
		var net: int = _capture_net(board, m, side)
		if net > best_net:
			best_net = net
			best = m
	if best != null and best_net >= -50:
		return best
	# 安靜推進壓敵
	for m2 in legal:
		if m2 == null or m2.is_flip or m2.is_capture:
			continue
		if MangqiAiEval.gives_free_capture(board, m2, side):
			continue
		return m2
	return null


## G11：fallback — 偏好安全安靜；仍無則任意合法
func _g11_fallback(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var safe_quiet: Array = []
	var safe_any: Array = []
	var flips: Array = []
	for m in legal:
		if m == null:
			continue
		if m.is_flip:
			flips.append(m)
			continue
		if MangqiAiEval.gives_free_capture(board, m, side):
			continue
		safe_any.append(m)
		if not m.is_capture:
			safe_quiet.append(m)
	if not safe_quiet.is_empty():
		return safe_quiet[_rng.randi_range(0, safe_quiet.size() - 1)]
	if not safe_any.is_empty():
		return safe_any[_rng.randi_range(0, safe_any.size() - 1)]
	if not flips.is_empty():
		return flips[_rng.randi_range(0, flips.size() - 1)]
	return legal[_rng.randi_range(0, legal.size() - 1)]


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _piece_value(t: MangqiPiece.Type, board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var v: int = int(VALUE.get(t, 100))
	if t == MangqiPiece.Type.SOLDIER and _find_revealed(board, _opp(side), MangqiPiece.Type.GENERAL) != null:
		v += SOLDIER_VS_GEN_BONUS
	return v


func _capture_net(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> int:
	if move == null or move.is_flip or not move.is_capture:
		return -9999
	var target: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if target == null or mover == null:
		return -9999
	var gain: int = _piece_value(target.type, board, side)
	# 落地若被反吃則扣自身（G3 已要求不送，此處保守）
	var hang: int = 0
	if MangqiAiEval.gives_free_capture(board, move, side):
		hang = _piece_value(mover.type, board, side)
	return gain - hang


func _flip_reason_score(board: MangqiBoard, side: MangqiPiece.ColorSide, x: int, y: int, leading: bool, trailing: bool) -> int:
	var score: int = 0
	var opp := _opp(side)
	# 1) 鄰己明將／車／馬
	for d in 4:
		var nx: int = x + _DX[d]
		var ny: int = y + _DY[d]
		if not board.is_in_bounds(nx, ny):
			continue
		var p: MangqiPiece = board.get_piece(nx, ny)
		if p == null or not p.is_on_board or not p.is_revealed:
			continue
		if p.color == side and (p.type == MangqiPiece.Type.GENERAL or p.type == MangqiPiece.Type.CHARIOT or p.type == MangqiPiece.Type.HORSE):
			score += 40
		if p.color == opp and (p.type == MangqiPiece.Type.GENERAL or p.type == MangqiPiece.Type.CHARIOT or p.type == MangqiPiece.Type.HORSE):
			score += 25  # 鄰敵大子：翻可能救命／反打
		if p.color == side and (p.type == MangqiPiece.Type.CHARIOT or p.type == MangqiPiece.Type.HORSE):
			# 打開動線
			score += 10
	# 3) 解除撞牆：己大子鄰此暗且己大子逃格少
	# 4) 劣勢暗密區
	if trailing:
		var dark_near := 0
		for dx2 in range(-2, 3):
			for dy2 in range(-2, 3):
				var ax: int = x + dx2
				var ay: int = y + dy2
				if not board.is_in_bounds(ax, ay):
					continue
				var q: MangqiPiece = board.get_piece(ax, ay)
				if q != null and q.is_on_board and not q.is_revealed:
					dark_near += 1
		if dark_near >= 3:
			score += 20
	# 減分：領先時翻對方深處無支援
	if leading:
		var own_support := false
		for d2 in 4:
			var sx: int = x + _DX[d2]
			var sy: int = y + _DY[d2]
			if not board.is_in_bounds(sx, sy):
				continue
			var sp: MangqiPiece = board.get_piece(sx, sy)
			if sp != null and sp.is_on_board and sp.is_revealed and sp.color == side:
				own_support = true
				break
		if not own_support:
			score -= 30
	# 禁：為炮架翻（本家無炮架）— 不額外加「炮旁」分，已刪
	return score


func _material_lead(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var score := 0
	var opp := _opp(side)
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed:
				continue
			var v: int = _piece_value(p.type, board, side)
			if p.color == side:
				score += v
			elif p.color == opp:
				score -= v
	return score


func _count_revealed(board: MangqiBoard, color: MangqiPiece.ColorSide) -> int:
	var n := 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and p.is_on_board and p.is_revealed and p.color == color:
				n += 1
	return n


func _sole_revealed_enemy(board: MangqiBoard, side: MangqiPiece.ColorSide) -> Variant:
	var opp := _opp(side)
	var found = null
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed or p.color != opp:
				continue
			if found != null:
				return null
			found = [x, y, p]
	return found


func _cells_between(x0: int, y0: int, x1: int, y1: int) -> Array:
	var out: Array = []
	if x0 == x1:
		var step: int = 1 if y1 > y0 else -1
		var y: int = y0 + step
		while y != y1:
			out.append(Vector2i(x0, y))
			y += step
	elif y0 == y1:
		var stepx: int = 1 if x1 > x0 else -1
		var x: int = x0 + stepx
		while x != x1:
			out.append(Vector2i(x, y0))
			x += stepx
	return out


func _is_edge(x: int, y: int) -> bool:
	return x == 0 or y == 0 or x == MangqiBoard.WIDTH - 1 or y == MangqiBoard.HEIGHT - 1


func _find_revealed(board: MangqiBoard, color: MangqiPiece.ColorSide, ptype: MangqiPiece.Type) -> Variant:
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed:
				continue
			if p.color == color and p.type == ptype:
				return [x, y, p]
	return null


func _side_revealed(board: MangqiBoard, color: MangqiPiece.ColorSide, ptype: MangqiPiece.Type) -> Array:
	var out: Array = []
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed:
				continue
			if p.color == color and p.type == ptype:
				out.append([x, y, p])
	return out


func _opp(side: MangqiPiece.ColorSide) -> MangqiPiece.ColorSide:
	return MangqiPiece.ColorSide.BLACK if side == MangqiPiece.ColorSide.RED else MangqiPiece.ColorSide.RED
