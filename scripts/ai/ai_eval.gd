## Shared AI helpers — port of Unity Mangqi.AI.AiEval (+ Hidden perfect-info helpers)
class_name MangqiAiEval
extends RefCounted

const GENERAL_VALUE: int = 10000
static var _validator: MangqiMoveValidator = MangqiMoveValidator.new()

static func material_value(t: MangqiPiece.Type) -> int:
	if t == MangqiPiece.Type.GENERAL:
		return GENERAL_VALUE
	return 90 - int(t) * 12

static func legal_moves(board: MangqiBoard, side: MangqiPiece.ColorSide) -> Array:
	return _validator.get_legal_moves(board, side)

static func is_general_capture(board: MangqiBoard, move: MangqiMove) -> bool:
	if move == null or move.is_flip or not move.is_capture:
		return false
	var t: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	return t != null and t.is_revealed and t.type == MangqiPiece.Type.GENERAL

static func capture_gain(board: MangqiBoard, move: MangqiMove) -> int:
	if move == null or move.is_flip:
		return 0
	var t: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	if t == null or not t.is_revealed:
		return 0
	return material_value(t.type)

static func mover_value(board: MangqiBoard, move: MangqiMove) -> int:
	if move == null or move.is_flip:
		return 0
	var p: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if p == null or not p.is_revealed:
		return 0
	return material_value(p.type)

## Net trade after a capture/move: gain − hanging cost of the landed piece.
## Positive = good trade; negative = suicidal / losing exchange.
static func net_trade(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> int:
	if move == null or move.is_flip:
		return 0
	var gain: int = capture_gain(board, move)
	var sim: MangqiBoard = board.clone()
	var applied := MangqiMove.new(move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture)
	var t: MangqiPiece = sim.get_piece(applied.to_x, applied.to_y)
	if t != null and t.is_revealed and t.color != side:
		applied.is_capture = true
	sim.apply_move(applied)
	var hang: int = 0
	if is_under_attack(sim, applied.to_x, applied.to_y, side):
		var landed: MangqiPiece = sim.get_piece(applied.to_x, applied.to_y)
		if landed != null:
			hang = material_value(landed.type)
	return gain - hang

static func material_balance(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var opp: MangqiPiece.ColorSide = (
		MangqiPiece.ColorSide.BLACK
		if side == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)
	var score: int = 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				continue
			if not p.is_revealed:
				continue
			var v: int = material_value(p.type)
			if p.color == side:
				score += v
			elif p.color == opp:
				score -= v
	return score

## Perfect-info material (face-down pieces counted by true identity).
static func material_balance_perfect(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var opp: MangqiPiece.ColorSide = (
		MangqiPiece.ColorSide.BLACK
		if side == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)
	var score: int = 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				continue
			var v: int = material_value(p.type)
			if p.color == side:
				score += v
			elif p.color == opp:
				score -= v
	return score

static func count_dark(board: MangqiBoard) -> int:
	var n: int = 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and p.is_on_board and not p.is_revealed:
				n += 1
	return n

static func is_under_attack(board: MangqiBoard, x: int, y: int, defender_side: MangqiPiece.ColorSide) -> bool:
	var target: MangqiPiece = board.get_piece(x, y)
	if target == null or not target.is_on_board or not target.is_revealed:
		return false
	var attacker_side: MangqiPiece.ColorSide = (
		MangqiPiece.ColorSide.BLACK
		if defender_side == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for d in 4:
		var ax: int = x + dx[d]
		var ay: int = y + dy[d]
		var atk: MangqiPiece = board.get_piece(ax, ay)
		if atk == null or not atk.is_on_board or not atk.is_revealed:
			continue
		if atk.color != attacker_side:
			continue
		if MangqiCaptureRules.can_capture(atk, target):
			return true
	return false

static func gives_free_capture(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if move.is_flip:
		return false
	var sim: MangqiBoard = board.clone()
	var m := MangqiMove.new(move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture)
	var t: MangqiPiece = sim.get_piece(m.to_x, m.to_y)
	if t != null and t.is_revealed and t.color != side:
		m.is_capture = true
	sim.apply_move(m)
	return is_under_attack(sim, m.to_x, m.to_y, side)

## Sum of material of own revealed pieces currently hanging.
static func hanging_own_value(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var total: int = 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed or p.color != side:
				continue
			if is_under_attack(board, x, y, side):
				total += material_value(p.type)
	return total

static func own_general_threatened(board: MangqiBoard, side: MangqiPiece.ColorSide) -> bool:
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed:
				continue
			if p.color != side or p.type != MangqiPiece.Type.GENERAL:
				continue
			if is_under_attack(board, x, y, side):
				return true
	return false

## Best immediate capture gain opponent can take on this board.
static func best_opponent_capture_gain(board: MangqiBoard, opp: MangqiPiece.ColorSide) -> int:
	var worst: int = 0
	var opp_moves: Array = legal_moves(board, opp)
	for om in opp_moves:
		if om.is_flip:
			continue
		var gain: int = capture_gain(board, om)
		if MangqiAiEval.is_general_capture(board, om):
			gain += 50000
		if gain > worst:
			worst = gain
	return worst

## Static eval from side's view. Terminal = wipe-all (not 將 alone).
static func evaluate(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var opp: MangqiPiece.ColorSide = (
		MangqiPiece.ColorSide.BLACK
		if side == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)
	if board.count_pieces(opp) == 0:
		return 100000
	if board.count_pieces(side) == 0:
		return -100000
	var score: int = material_balance(board, side)
	# Soft penalty: own revealed pieces hanging.
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed or p.color != side:
				continue
			if is_under_attack(board, x, y, side):
				var pen: int = material_value(p.type) / 2
				if p.type == MangqiPiece.Type.GENERAL:
					pen = material_value(p.type)  # king safety: full hang cost
				score -= pen
	return score

## Perfect-info static eval (Hidden AI). Counts dark pieces + heavier king safety.
static func evaluate_perfect(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var opp: MangqiPiece.ColorSide = (
		MangqiPiece.ColorSide.BLACK
		if side == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)
	if board.count_pieces(opp) == 0:
		return 100000
	if board.count_pieces(side) == 0:
		return -100000
	var score: int = material_balance_perfect(board, side)
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or p.color != side:
				continue
			# Only revealed pieces can be captured, but Hidden knows identities for planning.
			if not p.is_revealed:
				continue
			if is_under_attack(board, x, y, side):
				var pen: int = material_value(p.type) * 3 / 4
				if p.type == MangqiPiece.Type.GENERAL:
					pen = material_value(p.type) + 2000
				score -= pen
	return score

static func simulate_move(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> MangqiBoard:
	var sim: MangqiBoard = board.clone()
	var applied := MangqiMove.new(move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture)
	var target: MangqiPiece = sim.get_piece(applied.to_x, applied.to_y)
	if not applied.is_flip and target != null and target.is_revealed and target.color != side:
		applied.is_capture = true
	sim.apply_move(applied)
	return sim

## Absolute policy (all difficulties): own pawn capturing the enemy general,
## else any same-rank capture. Empty if neither exists. Does not change legality.
static func priority_captures(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> Array:
	var pawn_gen: Array = []
	var same_rank: Array = []
	if board == null:
		return pawn_gen
	for m in legal:
		if m == null or m.is_flip or not m.is_capture:
			continue
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		var target: MangqiPiece = board.get_piece(m.to_x, m.to_y)
		if mover == null or target == null:
			continue
		if not mover.is_revealed or not target.is_revealed:
			continue
		if mover.color != side or target.color == side:
			continue
		if mover.type == MangqiPiece.Type.SOLDIER and target.type == MangqiPiece.Type.GENERAL:
			pawn_gen.append(m)
		elif int(mover.type) == int(target.type):
			same_rank.append(m)
	if not pawn_gen.is_empty():
		return pawn_gen
	return same_rank

## 2026-11-22 禁送子硬閘：安靜送子（著後落地可被立刻吃且 net_trade<=0）或虧喫（net_trade<0）。
## 吃對方將／帥，或先吃等值子的對等交換（net_trade==0）不是送子。
## 走到對方車旁等人家先吃不算對等交換。
static func same_move(a: MangqiMove, b: MangqiMove) -> bool:
	if a == null or b == null:
		return false
	return (
		int(a.from_x) == int(b.from_x)
		and int(a.from_y) == int(b.from_y)
		and int(a.to_x) == int(b.to_x)
		and int(a.to_y) == int(b.to_y)
		and bool(a.is_flip) == bool(b.is_flip)
	)

static func is_sacrifice_move(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if board == null or move == null or move.is_flip:
		return false
	if is_general_capture(board, move):
		return false
	var gain: int = capture_gain(board, move)
	var is_cap: bool = bool(move.is_capture) or gain > 0
	var net: int = net_trade(board, move, side)
	if is_cap:
		return net < 0
	return gives_free_capture(board, move, side) and net <= 0

## 若還有非送子合法著，丟掉全部送子著；全部都是送子時原樣返回。
static func filter_sacrifice_moves(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> Array:
	if legal == null or legal.is_empty():
		return legal
	var kept: Array = []
	for m in legal:
		if not is_sacrifice_move(board, m, side):
			kept.append(m)
	if kept.is_empty():
		return legal
	return kept

## 出口硬閘：若選步是送子且另有非送子著，改回第一個非送子著。
static func apply_sacrifice_gate(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array, chosen: MangqiMove) -> MangqiMove:
	if chosen == null:
		return null
	var kept: Array = filter_sacrifice_moves(board, side, legal)
	if kept.is_empty():
		return chosen
	for m in kept:
		if same_move(m, chosen):
			return chosen
	return kept[0]
