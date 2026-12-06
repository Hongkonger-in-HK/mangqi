## 冚棋 rules: Xiangqi + dark assumed-identity first move + advisor/elephant exception.
class_name MangqiKamRules
extends RefCounted

const CHASE_LIMIT := 6
const CHECK_LIMIT := 6
const NO_CAPTURE_DRAW_PLIES := 40

var board: MangqiKamBoard
var side_to_move: int = MangqiKamPiece.ColorSide.RED
var outcome: int = MangqiWinCondition.Outcome.NONE
var last_message: String = ""
var plies_played: int = 0
var no_capture_plies: int = 0

## Blind-capture private logs: side → Array of type names lost (only that side may see).
var private_loss_log: Dictionary = {
	MangqiKamPiece.ColorSide.RED: [],
	MangqiKamPiece.ColorSide.BLACK: [],
}
## Public capture log entries: { "side": capturer, "label": String, "blind": bool }
var public_captures: Array = []

## Long-check: consecutive checks by the side that just moved.
var consecutive_checks: int = 0
var last_check_side: int = -1

## Long-chase: chase same enemy piece id consecutively by same side.
var chase_piece_id: int = -1
var chase_side: int = -1
var chase_count: int = 0

## Warnings for UI
var chase_warning: String = ""
var check_warning: String = ""

func _init() -> void:
	board = MangqiKamBoard.new()

func start_new(rng: RandomNumberGenerator = null) -> void:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	board.setup_initial(rng)
	side_to_move = MangqiKamPiece.ColorSide.RED
	outcome = MangqiWinCondition.Outcome.NONE
	last_message = "紅先"
	plies_played = 0
	no_capture_plies = 0
	private_loss_log = {
		MangqiKamPiece.ColorSide.RED: [],
		MangqiKamPiece.ColorSide.BLACK: [],
	}
	public_captures.clear()
	consecutive_checks = 0
	last_check_side = -1
	chase_piece_id = -1
	chase_side = -1
	chase_count = 0
	chase_warning = ""
	check_warning = ""

func is_finished() -> bool:
	return outcome != MangqiWinCondition.Outcome.NONE

func resign(side: int) -> void:
	if is_finished():
		return
	# ColorSide ints align with MangqiPiece (RED=0, BLACK=1).
	outcome = MangqiWinCondition.on_resign(side as MangqiPiece.ColorSide)
	last_message = "認輸"

func get_legal_moves(side: int = -1) -> Array:
	if side < 0:
		side = side_to_move
	var raw: Array = _pseudo_legal_moves(side)
	var legal: Array = []
	for m in raw:
		var mv: MangqiKamMove = m
		if _leaves_self_in_check(side, mv):
			continue
		legal.append(mv)
	return legal

func is_legal(move: MangqiKamMove) -> bool:
	if is_finished() or move == null:
		return false
	for m in get_legal_moves():
		var mv: MangqiKamMove = m
		if mv.from_x == move.from_x and mv.from_y == move.from_y and mv.to_x == move.to_x and mv.to_y == move.to_y:
			return true
	return false

func try_apply(move: MangqiKamMove) -> bool:
	if not is_legal(move):
		return false
	var side: int = side_to_move
	var piece: MangqiKamPiece = board.get_piece(move.from_x, move.from_y)
	if piece == null or piece.color != side:
		return false
	var victim: MangqiKamPiece = board.get_piece(move.to_x, move.to_y)
	var was_capture := victim != null
	var victim_was_dark := victim != null and not victim.is_revealed
	var victim_id := victim.id if victim != null else -1

	# Capture / move
	board.remove_piece(move.from_x, move.from_y)
	if victim != null:
		victim.is_on_board = false
		board.remove_piece(move.to_x, move.to_y)
		_record_capture(side, victim, victim_was_dark)
	board.set_piece(move.to_x, move.to_y, piece)

	# Reveal after first move/capture
	var just_revealed := false
	if not piece.is_revealed:
		piece.is_revealed = true
		just_revealed = true
		last_message = "揭棋：%s" % piece.display_name()
	elif was_capture:
		if victim_was_dark:
			last_message = "吃暗子"
		else:
			last_message = "吃%s" % _victim_public_name_for_log(victim, victim_was_dark)
	else:
		last_message = "移動"

	plies_played += 1
	if was_capture:
		no_capture_plies = 0
	else:
		no_capture_plies += 1

	# Switch side
	side_to_move = MangqiKamPiece.ColorSide.BLACK if side == MangqiKamPiece.ColorSide.RED else MangqiKamPiece.ColorSide.RED

	# Long chase update (attacker = side that just moved)
	_update_chase(side, move, victim_id if was_capture else -1)

	# Check / mate / stalemate / draw / chase-check loss
	var opp: int = side_to_move
	var in_check := is_in_check(opp)
	if in_check:
		if last_check_side == side:
			consecutive_checks += 1
		else:
			consecutive_checks = 1
			last_check_side = side
		check_warning = "長將（%d/%d）" % [consecutive_checks, CHECK_LIMIT]
		if consecutive_checks > CHECK_LIMIT:
			outcome = _win_for_opponent(side)
			last_message = "長將超過 %d 回，判負" % CHECK_LIMIT
			return true
	else:
		consecutive_checks = 0
		last_check_side = -1
		check_warning = ""

	if chase_count > CHASE_LIMIT and chase_side == side:
		outcome = _win_for_opponent(side)
		last_message = "長捉超過 %d 回，判負" % CHASE_LIMIT
		return true

	if no_capture_plies >= NO_CAPTURE_DRAW_PLIES:
		outcome = MangqiWinCondition.Outcome.DRAW
		last_message = "連續 %d 步無吃子，和棋" % NO_CAPTURE_DRAW_PLIES
		return true

	# Capturing general wins
	if was_capture and victim != null and victim.type == MangqiKamPiece.Type.GENERAL:
		outcome = _win_for(side)
		last_message = "吃將／帥"
		return true

	var opp_moves: Array = get_legal_moves(opp)
	if opp_moves.is_empty():
		if in_check:
			outcome = _win_for(side)
			last_message = "將死"
		else:
			outcome = _win_for(side)
			last_message = "困斃"
		return true

	if in_check:
		last_message = ("將軍" if not just_revealed else last_message + "·將軍")
	if chase_count >= 4 and chase_side == side:
		chase_warning = "長捉（%d/%d）" % [chase_count, CHASE_LIMIT]
	else:
		if chase_count > 0 and chase_side == side:
			chase_warning = "長捉（%d/%d）" % [chase_count, CHASE_LIMIT]
		elif chase_side != side:
			pass
	return true

func _victim_public_name_for_log(victim: MangqiKamPiece, was_dark: bool) -> String:
	if was_dark:
		return "暗子"
	return victim.display_name()

func _record_capture(capturer: int, victim: MangqiKamPiece, was_dark: bool) -> void:
	var victim_side: int = victim.color
	if was_dark:
		# Only victim side sees real type
		(private_loss_log[victim_side] as Array).append(victim.display_name())
		public_captures.append({"side": capturer, "label": "暗子", "blind": true})
	else:
		(private_loss_log[victim_side] as Array).append(victim.display_name())
		public_captures.append({"side": capturer, "label": victim.display_name(), "blind": false})

func _win_for(side: int) -> int:
	return MangqiWinCondition.Outcome.RED_WIN if side == MangqiKamPiece.ColorSide.RED else MangqiWinCondition.Outcome.BLACK_WIN

func _win_for_opponent(side: int) -> int:
	return MangqiWinCondition.Outcome.BLACK_WIN if side == MangqiKamPiece.ColorSide.RED else MangqiWinCondition.Outcome.RED_WIN

func is_in_check(side: int) -> bool:
	var gpos := board.find_general(side as MangqiKamPiece.ColorSide)
	if gpos.x < 0:
		return true  # no general = "checkmated" state
	var attacker: int = MangqiKamPiece.ColorSide.BLACK if side == MangqiKamPiece.ColorSide.RED else MangqiKamPiece.ColorSide.RED
	return _square_attacked_by(gpos.x, gpos.y, attacker)

func _square_attacked_by(tx: int, ty: int, attacker: int) -> bool:
	for x in MangqiKamBoard.W:
		for y in MangqiKamBoard.H:
			var p: MangqiKamPiece = board.get_piece(x, y)
			if p == null or p.color != attacker:
				continue
			if _can_attack_square(p, x, y, tx, ty):
				return true
	return false

## Does piece at (fx,fy) attack (tx,ty) using effective type (honest: dark→assumed)?
func _can_attack_square(p: MangqiKamPiece, fx: int, fy: int, tx: int, ty: int) -> bool:
	var et: int = board.effective_type(p, fx, fy)
	var allow_palace_break := p.is_revealed
	var allow_river_cross := p.is_revealed
	return _raw_can_reach(et, p.color, fx, fy, tx, ty, true, allow_palace_break, allow_river_cross)

func _leaves_self_in_check(side: int, move: MangqiKamMove) -> bool:
	var piece: MangqiKamPiece = board.get_piece(move.from_x, move.from_y)
	var victim: MangqiKamPiece = board.get_piece(move.to_x, move.to_y)
	board.remove_piece(move.from_x, move.from_y)
	if victim != null:
		board.remove_piece(move.to_x, move.to_y)
	board.set_piece(move.to_x, move.to_y, piece)
	var was_rev := piece.is_revealed
	# Temporarily treat as revealed for post-move attack lines of THIS piece only when checking
	# flying general / pins — actually effective_type uses is_revealed; after move dark would reveal.
	# Spec: reveal happens after move completes. For legality (must resolve check), use post-reveal
	# identity for the moving piece's blocking... For "does this leave me in check", opponent
	# attacks use their effective types; our general safety. Moving dark piece becomes revealed
	# so its type for blocking flying-general is real type after move.
	piece.is_revealed = true
	var bad := is_in_check(side)
	# Also flying general: if generals face with empty file, side to move left themselves illegal
	if not bad:
		bad = _generals_facing()
	piece.is_revealed = was_rev
	board.remove_piece(move.to_x, move.to_y)
	board.set_piece(move.from_x, move.from_y, piece)
	if victim != null:
		board.set_piece(move.to_x, move.to_y, victim)
	return bad

func _generals_facing() -> bool:
	var r := board.find_general(MangqiKamPiece.ColorSide.RED)
	var b := board.find_general(MangqiKamPiece.ColorSide.BLACK)
	if r.x < 0 or b.x < 0 or r.x != b.x:
		return false
	var lo := mini(r.y, b.y) + 1
	var hi := maxi(r.y, b.y)
	for y in range(lo, hi):
		if board.get_piece(r.x, y) != null:
			return false
	return true

func _pseudo_legal_moves(side: int) -> Array:
	var out: Array = []
	for x in MangqiKamBoard.W:
		for y in MangqiKamBoard.H:
			var p: MangqiKamPiece = board.get_piece(x, y)
			if p == null or p.color != side:
				continue
			var et: int = board.effective_type(p, x, y)
			var allow_palace_break := p.is_revealed
			var allow_river_cross := p.is_revealed
			var targets: Array = _generate_targets(et, side, x, y, allow_palace_break, allow_river_cross)
			for t in targets:
				var tx: int = t.x
				var ty: int = t.y
				var dest: MangqiKamPiece = board.get_piece(tx, ty)
				if dest != null and dest.color == side:
					continue
				out.append(MangqiKamMove.new(x, y, tx, ty))
	return out

func _generate_targets(et: int, side: int, x: int, y: int, allow_palace_break: bool, allow_river_cross: bool) -> Array:
	var out: Array = []
	match et:
		MangqiKamPiece.Type.GENERAL:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if board.is_in_bounds(nx, ny) and MangqiKamBoard.in_palace(nx, ny, side as MangqiKamPiece.ColorSide):
					out.append(Vector2i(nx, ny))
		MangqiKamPiece.Type.ADVISOR:
			for d in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
				var nx2: int = x + d.x
				var ny2: int = y + d.y
				if not board.is_in_bounds(nx2, ny2):
					continue
				if allow_palace_break or MangqiKamBoard.in_palace(nx2, ny2, side as MangqiKamPiece.ColorSide):
					out.append(Vector2i(nx2, ny2))
		MangqiKamPiece.Type.ELEPHANT:
			for d in [Vector2i(2, 2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(-2, -2)]:
				var nx3: int = x + d.x
				var ny3: int = y + d.y
				var ex: int = x + int(d.x / 2)
				var ey: int = y + int(d.y / 2)
				if not board.is_in_bounds(nx3, ny3):
					continue
				if board.get_piece(ex, ey) != null:
					continue  # blocked eye
				if not allow_river_cross and not MangqiKamBoard.on_own_half(ny3, side as MangqiKamPiece.ColorSide):
					continue
				out.append(Vector2i(nx3, ny3))
		MangqiKamPiece.Type.HORSE:
			# Horse: block + destination pairs
			var horse_moves := [
				{"block": Vector2i(1, 0), "dest": Vector2i(2, 1)},
				{"block": Vector2i(1, 0), "dest": Vector2i(2, -1)},
				{"block": Vector2i(-1, 0), "dest": Vector2i(-2, 1)},
				{"block": Vector2i(-1, 0), "dest": Vector2i(-2, -1)},
				{"block": Vector2i(0, 1), "dest": Vector2i(1, 2)},
				{"block": Vector2i(0, 1), "dest": Vector2i(-1, 2)},
				{"block": Vector2i(0, -1), "dest": Vector2i(1, -2)},
				{"block": Vector2i(0, -1), "dest": Vector2i(-1, -2)},
			]
			for hm in horse_moves:
				var blk: Vector2i = hm["block"]
				var dst: Vector2i = hm["dest"]
				var bx: int = x + blk.x
				var by: int = y + blk.y
				var dx: int = x + dst.x
				var dy: int = y + dst.y
				if not board.is_in_bounds(dx, dy):
					continue
				if board.get_piece(bx, by) != null:
					continue
				out.append(Vector2i(dx, dy))
		MangqiKamPiece.Type.CHARIOT:
			_ray_targets(x, y, out, false)
		MangqiKamPiece.Type.CANNON:
			_cannon_targets(x, y, out)
		MangqiKamPiece.Type.SOLDIER:
			var fwd: int = -1 if side == MangqiKamPiece.ColorSide.RED else 1
			var fy: int = y + fwd
			if board.is_in_bounds(x, fy):
				out.append(Vector2i(x, fy))
			if MangqiKamBoard.crossed_river(y, side as MangqiKamPiece.ColorSide):
				if board.is_in_bounds(x + 1, y):
					out.append(Vector2i(x + 1, y))
				if board.is_in_bounds(x - 1, y):
					out.append(Vector2i(x - 1, y))
		_:
			pass
	return out

func _ray_targets(x: int, y: int, out: Array, _unused: bool) -> void:
	for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var cx: int = x + dir.x
		var cy: int = y + dir.y
		while board.is_in_bounds(cx, cy):
			var occ: MangqiKamPiece = board.get_piece(cx, cy)
			out.append(Vector2i(cx, cy))
			if occ != null:
				break
			cx += dir.x
			cy += dir.y

func _cannon_targets(x: int, y: int, out: Array) -> void:
	for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var cx: int = x + dir.x
		var cy: int = y + dir.y
		var seen_screen := false
		while board.is_in_bounds(cx, cy):
			var occ: MangqiKamPiece = board.get_piece(cx, cy)
			if not seen_screen:
				if occ == null:
					out.append(Vector2i(cx, cy))
				else:
					seen_screen = true
			else:
				if occ != null:
					out.append(Vector2i(cx, cy))
					break
			cx += dir.x
			cy += dir.y

func _raw_can_reach(et: int, side: int, fx: int, fy: int, tx: int, ty: int, for_capture: bool, allow_palace_break: bool, allow_river_cross: bool) -> bool:
	var targets: Array = _generate_targets(et, side, fx, fy, allow_palace_break, allow_river_cross)
	# Cannon/chariot generation already includes capture squares; for attack check dest must be reachable.
	for t in targets:
		if t.x == tx and t.y == ty:
			# For non-cannon, if dest empty and for_capture — still "attacks" empty? for check we need piece there.
			# _can_attack_square is only called to see if king square is attacked; dest has king.
			if et == MangqiKamPiece.Type.CANNON:
				# Cannon only "attacks" (captures) over screen; empty move is not attack.
				# Our _cannon_targets adds both empty slides and capture-over-screen.
				# Distinguishing: if no screen between, it's a quiet move not an attack.
				return _cannon_is_capture_path(fx, fy, tx, ty)
			return true
	return false

func _cannon_is_capture_path(fx: int, fy: int, tx: int, ty: int) -> bool:
	if fx != tx and fy != ty:
		return false
	var dx: int = 0 if fx == tx else (1 if tx > fx else -1)
	var dy: int = 0 if fy == ty else (1 if ty > fy else -1)
	var cx: int = fx + dx
	var cy: int = fy + dy
	var screens := 0
	while cx != tx or cy != ty:
		if board.get_piece(cx, cy) != null:
			screens += 1
		cx += dx
		cy += dy
	return screens == 1

func _update_chase(side: int, move: MangqiKamMove, captured_id: int) -> void:
	# If we captured the chased piece, reset.
	if captured_id >= 0 and captured_id == chase_piece_id:
		chase_piece_id = -1
		chase_count = 0
		chase_side = -1
		chase_warning = ""
		return
	# Find enemy pieces newly (still) under attack by this side after the move.
	var threatened: Array = _threatened_enemy_ids(side)
	if threatened.is_empty():
		chase_piece_id = -1
		chase_count = 0
		chase_side = -1
		chase_warning = ""
		return
	# Prefer continuing chase on same id if still threatened
	if chase_side == side and chase_piece_id >= 0 and chase_piece_id in threatened:
		chase_count += 1
	elif threatened.size() == 1:
		# Start / switch chase to the sole threatened piece
		var nid: int = threatened[0]
		if chase_side == side and nid == chase_piece_id:
			chase_count += 1
		else:
			chase_piece_id = nid
			chase_side = side
			chase_count = 1
	else:
		# Multiple threats — if previous chase target still in list, continue; else reset to none continuous
		if chase_side == side and chase_piece_id in threatened:
			chase_count += 1
		else:
			chase_piece_id = -1
			chase_count = 0
			chase_side = -1
			chase_warning = ""
			return
	chase_warning = "長捉（%d/%d）" % [chase_count, CHASE_LIMIT]

func _threatened_enemy_ids(side: int) -> Array:
	var out: Array = []
	for x in MangqiKamBoard.W:
		for y in MangqiKamBoard.H:
			var p: MangqiKamPiece = board.get_piece(x, y)
			if p == null or p.color == side:
				continue
			if p.type == MangqiKamPiece.Type.GENERAL:
				continue  # checks handled separately
			if _square_attacked_by(x, y, side):
				out.append(p.id)
	return out

func private_losses_for(side: int) -> Array:
	return private_loss_log.get(side, [])
