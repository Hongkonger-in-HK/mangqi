## Stack blind-chess rules: flip / descend / capture / step / vertical capture; win by wipe or no moves.
## Only tops move. Landing: cross-layer moves end at max(1, src_h-1); same-layer 吃/踏爬 exempt
## (peer dest_h==src_h, or climb onto dest_h==src_h-1 landing at src_h).
## Low-2+ enemy revealed: STEP only (no kill, +1 height); enemy STEP needs equal-or-stronger rank.
class_name MangqiStackRules
extends RefCounted

var board: MangqiStackBoard
var side_to_move: MangqiPiece.ColorSide = MangqiPiece.ColorSide.RED
var plies_played: int = 0
var color_assigned: bool = false
var human_is_red: bool = true  # after first flip in PvAI; unused in pure rules
var outcome: int = MangqiWinCondition.Outcome.NONE
var last_message: String = ""
var captured_log: Array = []  # MangqiPiece removed by capture

func _init() -> void:
	board = MangqiStackBoard.new()

func start_new(rng: RandomNumberGenerator = null) -> void:
	board.setup_initial(rng)
	side_to_move = MangqiPiece.ColorSide.RED
	plies_played = 0
	color_assigned = false
	outcome = MangqiWinCondition.Outcome.NONE
	last_message = ""
	captured_log.clear()

func is_finished() -> bool:
	return outcome != MangqiWinCondition.Outcome.NONE

func resign(side: MangqiPiece.ColorSide) -> void:
	if is_finished():
		return
	outcome = MangqiWinCondition.on_resign(side)
	last_message = "認輸"

## Target stack height of mover after a cross-layer action.
static func target_final_height(src_h: int) -> int:
	return maxi(1, src_h - 1)

## Same-layer peer/climb actions skip the landing-down constraint.
## Peer: dest_h == src_h. Climb onto one-lower: dest_h == src_h-1 and final_h == src_h.
static func landing_ok(src_h: int, dest_h: int, final_h: int) -> bool:
	if dest_h == src_h:
		return true
	if dest_h == src_h - 1 and final_h == src_h:
		return true
	return final_h == target_final_height(src_h)

func get_legal_moves(side: MangqiPiece.ColorSide = side_to_move) -> Array:
	var moves: Array = []
	if board == null or is_finished():
		return moves
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for x in MangqiStackBoard.WIDTH:
		for y in MangqiStackBoard.HEIGHT:
			var top: MangqiPiece = board.top_at(x, y)
			if top == null or not top.is_on_board:
				continue
			if not top.is_revealed:
				# Anyone may flip any dark top before/after color assign (classic style).
				moves.append(MangqiStackMove.new(MangqiStackMove.Kind.FLIP, x, y, x, y))
				continue
			if color_assigned and top.color != side:
				continue
			if not color_assigned:
				# Before color: only flips are legal.
				continue
			# Vertical capture: same cell, own top eats enemy revealed immediately below.
			# After remove-below, height = src_h - 1 = target_final.
			var below: MangqiPiece = board.piece_below_top(x, y)
			if below != null and below.is_revealed and below.color != top.color \
					and MangqiCaptureRules.can_capture(top, below):
				moves.append(MangqiStackMove.new(MangqiStackMove.Kind.VCAPTURE, x, y, x, y))
			var src_h: int = board.height_at(x, y)
			for d in 4:
				var nx: int = x + dx[d]
				var ny: int = y + dy[d]
				if not board.is_in_bounds(nx, ny):
					continue
				var dest_h: int = board.height_at(nx, ny)
				var dest_top: MangqiPiece = board.top_at(nx, ny)
				var room: bool = dest_h < MangqiStackBoard.MAX_STACK
				# Enemy revealed top — capture / same-layer·low-1 climb / low-2+ step
				if dest_top != null and dest_top.is_revealed and dest_top.color != top.color:
					# Capture: same or low-1 only; low-2+ cannot capture.
					var height_ok: bool = (dest_h == src_h or dest_h == src_h - 1)
					var can_cap: bool = height_ok and MangqiCaptureRules.can_capture(top, dest_top)
					# CAPTURE final height = dest_h (pop victim then push mover).
					if can_cap and landing_ok(src_h, dest_h, dest_h):
						moves.append(MangqiStackMove.new(MangqiStackMove.Kind.CAPTURE, x, y, nx, ny))
					# t620／部分覆寫 2026-11-22：只禁「單向被吃」踏（例：將不可踏兵）。
					# 雙方可互吃（兵↔卒、車↔車等）時 STEP 與 CAPTURE 並存。
					var enemy_can_eat: bool = MangqiCaptureRules.can_capture(dest_top, top)
					var i_can_eat: bool = MangqiCaptureRules.can_capture(top, dest_top)
					var ban_step_on_enemy: bool = enemy_can_eat and not i_can_eat
					# Same-layer / low-1 踏爬: dest_h in {src_h, src_h-1}; enemy needs 等級≥己 (equal+).
					# Climb +1; same-layer landing exempt.
					if room and (dest_h == src_h or dest_h == src_h - 1) \
							and MangqiCaptureRules.outranks_or_equal(top, dest_top) \
							and not ban_step_on_enemy:
						var climb_final: int = dest_h + 1
						if landing_ok(src_h, dest_h, climb_final):
							moves.append(MangqiStackMove.new(MangqiStackMove.Kind.STEP, x, y, nx, ny))
					# Low-2+ 踏: dest_h <= src_h-2; no kill; +1; must land at target_final.
					# No rank check (unlike same-layer climb); 同「只禁單向被吃」。
					if room and dest_h <= src_h - 2 and not ban_step_on_enemy:
						var step_final: int = dest_h + 1
						if landing_ok(src_h, dest_h, step_final):
							moves.append(MangqiStackMove.new(MangqiStackMove.Kind.STEP, x, y, nx, ny))
					continue
				# Step 踏爬 onto own or dark top — same layer or climb onto one-lower
				# (src_h == dest_h + 1 → land at src_h). No rank check for own/dark.
				if dest_top != null and room and (dest_h == src_h or dest_h == src_h - 1):
					if (not dest_top.is_revealed) or dest_top.color == top.color:
						var own_final: int = dest_h + 1
						if landing_ok(src_h, dest_h, own_final):
							moves.append(MangqiStackMove.new(MangqiStackMove.Kind.STEP, x, y, nx, ny))
						continue
				# Descend / walk: adjacent shorter stack (empty / leftover), room for +1.
				# Cross-layer → must end at target_final (dest_h + 1 == max(1, src_h - 1)).
				if dest_h < src_h and room:
					var desc_final: int = dest_h + 1
					if landing_ok(src_h, dest_h, desc_final):
						moves.append(MangqiStackMove.new(MangqiStackMove.Kind.DESCEND, x, y, nx, ny))
	# Opening: only flips.
	if plies_played == 0:
		var flips: Array = []
		for m in moves:
			if (m as MangqiStackMove).is_flip():
				flips.append(m)
		return flips
	return moves

func is_legal(move: MangqiStackMove) -> bool:
	if move == null:
		return false
	for m in get_legal_moves():
		var o := m as MangqiStackMove
		if o.kind == move.kind and o.from_x == move.from_x and o.from_y == move.from_y \
				and o.to_x == move.to_x and o.to_y == move.to_y:
			return true
	return false

func try_apply(move: MangqiStackMove) -> bool:
	if is_finished() or move == null:
		return false
	if not is_legal(move):
		last_message = "非法著法"
		return false
	match move.kind:
		MangqiStackMove.Kind.FLIP:
			var p: MangqiPiece = board.top_at(move.from_x, move.from_y)
			if p == null or p.is_revealed:
				return false
			p.is_revealed = true
			if not color_assigned:
				color_assigned = true
				side_to_move = p.color
				last_message = "翻開 %s；%s方行棋" % [p.display_name(), _side_name(side_to_move)]
			else:
				last_message = "翻開 %s" % p.display_name()
		MangqiStackMove.Kind.CAPTURE:
			# Adjacent: only tops leave their stacks; mover lands on dest.
			var mover: MangqiPiece = board.pop_top(move.from_x, move.from_y)
			var victim: MangqiPiece = board.pop_top(move.to_x, move.to_y)
			if mover == null or victim == null:
				return false
			victim.is_on_board = false
			captured_log.append(victim)
			board.push_top(move.to_x, move.to_y, mover)
			last_message = "吃 %s" % victim.display_name()
		MangqiStackMove.Kind.VCAPTURE:
			# Same cell: remove enemy revealed immediately under top; top stays; below stays.
			var top_p: MangqiPiece = board.top_at(move.from_x, move.from_y)
			var mid: MangqiPiece = board.remove_below_top(move.from_x, move.from_y)
			if top_p == null or mid == null:
				return false
			mid.is_on_board = false
			captured_log.append(mid)
			last_message = "垂直吃 %s" % mid.display_name()
		MangqiStackMove.Kind.DESCEND, MangqiStackMove.Kind.STEP:
			var mover2: MangqiPiece = board.pop_top(move.from_x, move.from_y)
			if mover2 == null:
				return false
			if not board.push_top(move.to_x, move.to_y, mover2):
				# rollback
				board.push_top(move.from_x, move.from_y, mover2)
				last_message = "堆滿無法落下"
				return false
			if move.kind == MangqiStackMove.Kind.STEP:
				last_message = "踏／移動"
			else:
				last_message = move.label()
		_:
			return false
	plies_played += 1
	_after_ply()
	return true

func _after_ply() -> void:
	_evaluate_wipe()
	if is_finished():
		return
	# Switch side after color assigned; first flip already set side to flipped color,
	# so opponent moves next.
	if color_assigned:
		side_to_move = MangqiPiece.ColorSide.BLACK if side_to_move == MangqiPiece.ColorSide.RED else MangqiPiece.ColorSide.RED
	_evaluate_no_moves()

func _evaluate_wipe() -> void:
	var red_n := board.count_pieces(MangqiPiece.ColorSide.RED)
	var black_n := board.count_pieces(MangqiPiece.ColorSide.BLACK)
	if black_n == 0 and red_n > 0:
		outcome = MangqiWinCondition.Outcome.RED_WIN
		last_message = "紅方吃光"
	elif red_n == 0 and black_n > 0:
		outcome = MangqiWinCondition.Outcome.BLACK_WIN
		last_message = "黑方吃光"
	elif red_n == 0 and black_n == 0:
		outcome = MangqiWinCondition.Outcome.DRAW
		last_message = "雙方無子"

func _evaluate_no_moves() -> void:
	if is_finished():
		return
	if not color_assigned:
		return
	var legals := get_legal_moves(side_to_move)
	if legals.is_empty():
		# Side to move has no legal action → loses.
		if side_to_move == MangqiPiece.ColorSide.RED:
			outcome = MangqiWinCondition.Outcome.BLACK_WIN
		else:
			outcome = MangqiWinCondition.Outcome.RED_WIN
		last_message = "%s方無合法著" % _side_name(side_to_move)

func _side_name(side: MangqiPiece.ColorSide) -> String:
	return "紅" if side == MangqiPiece.ColorSide.RED else "黑"
