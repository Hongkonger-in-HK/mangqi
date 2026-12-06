## Independent four-player (split-board) blind-chess rules.
## Does NOT touch classic MangqiMatchRules. Turn cycle is seat×half, not color×board.
class_name MangqiFourMatchRules
extends RefCounted

enum Half { LEFT, RIGHT }
## Fixed cycle: 玩家左 → 對手左 → 玩家右 → 對手右 → repeat.
enum Phase { PLAYER_LEFT, OPP_LEFT, PLAYER_RIGHT, OPP_RIGHT }

const LEFT_COLS := [0, 1, 2, 3]
const RIGHT_COLS := [4, 5, 6, 7]
const DIVIDER_LABELS := ["楚河", "漢界"]
## Acceptance only. Empty = random as usual. Set to "楚河" or "漢界" to force the next start_new_match.
static var debug_force_divider: String = ""

var board: MangqiBoard
var phase: int = Phase.PLAYER_LEFT
var plies_played: int = 0
var colors_assigned: bool = false
## 玩家／玩家1 colour after first flip; -1 before.
var player_color: int = -1
var opponent_color: int = -1
## Random one of 楚河 / 漢界 for this match.
var divider_label: String = "楚河"
var _forced_outcome: int = MangqiWinCondition.Outcome.NONE
## How many auto-passes chained this turn resolution (for UI/debug).
var last_pass_count: int = 0
## Same objects as classic. Four feeds one ply per phase; thresholds stay in those classes.
var draw_offer: MangqiDrawOffer
var chase_delay: MangqiChaseDelay
var _chase_offender: int = -1
var lost_by_chase: bool = false
## Optional Callable(move) before a flip is revealed (樂天).
var before_flip_hook: Callable = Callable()
## Piece ids that have already crossed 3↔4 once. Those pieces may not recross.
var _crossed_piece_ids: Dictionary = {}

func _init() -> void:
	board = MangqiBoard.new()
	draw_offer = MangqiDrawOffer.new()
	chase_delay = MangqiChaseDelay.new()

func start_new_match(rng: RandomNumberGenerator = null) -> void:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	board.setup_initial(rng)
	phase = Phase.PLAYER_LEFT
	plies_played = 0
	colors_assigned = false
	player_color = -1
	opponent_color = -1
	_forced_outcome = MangqiWinCondition.Outcome.NONE
	last_pass_count = 0
	draw_offer = MangqiDrawOffer.new()
	chase_delay = MangqiChaseDelay.new()
	_chase_offender = -1
	lost_by_chase = false
	_crossed_piece_ids = {}
	var forced := debug_force_divider.strip_edges()
	if forced in DIVIDER_LABELS:
		divider_label = forced
	else:
		divider_label = DIVIDER_LABELS[rng.randi_range(0, DIVIDER_LABELS.size() - 1)]

func get_outcome() -> int:
	if _forced_outcome != MangqiWinCondition.Outcome.NONE:
		return _forced_outcome
	if draw_offer != null and draw_offer.should_force_draw():
		return MangqiWinCondition.Outcome.DRAW
	# Four-player: a wipe of one side still wins, but both counts 0 is not a draw.
	# Classic MangqiWinCondition.evaluate is unchanged.
	return board_decisive_outcome(board)

## Like MangqiWinCondition.evaluate, except red==0 and black==0 is not DRAW.
static func board_decisive_outcome(board: MangqiBoard) -> int:
	var ev: int = MangqiWinCondition.evaluate(board)
	if ev == MangqiWinCondition.Outcome.DRAW:
		return MangqiWinCondition.Outcome.NONE
	return ev

func is_finished() -> bool:
	return get_outcome() != MangqiWinCondition.Outcome.NONE

func current_half() -> int:
	match phase:
		Phase.PLAYER_LEFT, Phase.OPP_LEFT:
			return Half.LEFT
		_:
			return Half.RIGHT

func current_actor_is_player() -> bool:
	return phase == Phase.PLAYER_LEFT or phase == Phase.PLAYER_RIGHT

func acting_color() -> int:
	if not colors_assigned:
		return -1
	return player_color if current_actor_is_player() else opponent_color

func half_cols(half: int) -> Array:
	return LEFT_COLS if half == Half.LEFT else RIGHT_COLS

func is_on_half(x: int, half: int) -> bool:
	if half == Half.LEFT:
		return x >= 0 and x <= 3
	return x >= 4 and x <= 7

## Half may be left when no opponent piece remains on it.
## Opponent pieces include face-down pieces the rules know belong to the other colour.
## Own face-down pieces do not block. Empty half counts as clear.
func half_cleared_for(side: int, half: int) -> bool:
	for x in half_cols(half):
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				continue
			if int(p.color) != side:
				return false
	return true

## Orthogonal adjacency with optional river crossing col3↔col4.
func are_adjacent_for(side: int, x1: int, y1: int, x2: int, y2: int) -> bool:
	if abs(x1 - x2) + abs(y1 - y2) != 1:
		return false
	# Crossing 楚河／漢界 (col 3↔4): the half being left must have no opponent pieces.
	if (x1 == 3 and x2 == 4) or (x1 == 4 and x2 == 3):
		if side < 0:
			return false
		var leaving_half: int = Half.LEFT if x1 == 3 else Half.RIGHT
		return half_cleared_for(side, leaving_half)
	return true

func is_river_step(from_x: int, to_x: int) -> bool:
	return (from_x == 3 and to_x == 4) or (from_x == 4 and to_x == 3)

func piece_has_crossed(piece_id: int) -> bool:
	return _crossed_piece_ids.has(int(piece_id))

func mark_piece_crossed(piece_id: int) -> void:
	_crossed_piece_ids[int(piece_id)] = true

func export_crossed_ids() -> Array:
	var out: Array = []
	for k in _crossed_piece_ids.keys():
		out.append(int(k))
	return out

func import_crossed_ids(raw) -> void:
	_crossed_piece_ids = {}
	if raw == null:
		return
	for v in raw:
		_crossed_piece_ids[int(v)] = true

func _side_for_move_check() -> int:
	## Before first flip, flips don't need a colour; non-flips are illegal anyway.
	if not colors_assigned:
		return MangqiPiece.ColorSide.RED  # placeholder; flips ignore side
	return acting_color()

func is_legal(move: MangqiMove) -> bool:
	if board == null or move == null:
		return false
	if _forced_outcome != MangqiWinCondition.Outcome.NONE:
		return false
	if get_outcome() != MangqiWinCondition.Outcome.NONE:
		return false
	if not board.is_in_bounds(move.from_x, move.from_y) or not board.is_in_bounds(move.to_x, move.to_y):
		return false
	var half: int = current_half()
	# First action of the game MUST be a flip on the LEFT half.
	if plies_played == 0:
		if not move.is_flip:
			return false
		if half != Half.LEFT or not is_on_half(move.from_x, Half.LEFT):
			return false
	if move.is_flip:
		if move.from_x != move.to_x or move.from_y != move.to_y:
			return false
		if not is_on_half(move.from_x, half):
			return false
		var dark: MangqiPiece = board.get_piece(move.from_x, move.from_y)
		return dark != null and dark.is_on_board and not dark.is_revealed
	# Move / capture: must have colour, piece on active half, own revealed.
	if not colors_assigned:
		return false
	var side: int = acting_color()
	if side < 0:
		return false
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover == null or not mover.is_on_board or not mover.is_revealed:
		return false
	if int(mover.color) != side:
		return false
	# Follow the half the piece is on now (col 0–3 / 4–7), not the half it started on.
	if not is_on_half(move.from_x, half):
		return false
	if not are_adjacent_for(side, move.from_x, move.from_y, move.to_x, move.to_y):
		return false
	# Already-crossed pieces may not step 3↔4 / 4↔3 again.
	if is_river_step(move.from_x, move.to_x) and piece_has_crossed(mover.id):
		return false
	var target: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	if target == null:
		return not move.is_capture
	if not target.is_on_board or not target.is_revealed:
		return false
	if int(target.color) == side:
		return false
	if not MangqiCaptureRules.can_capture(mover, target):
		return false
	return true

func get_legal_moves() -> Array:
	var moves: Array = []
	if board == null or is_finished():
		return moves
	var half: int = current_half()
	var side: int = acting_color()
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for x in half_cols(half):
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				continue
			if not p.is_revealed:
				# Opening: only left flips. Later: any hidden on this half.
				if plies_played == 0 and half != Half.LEFT:
					continue
				var flip := MangqiMove.new(x, y, x, y, true)
				if is_legal(flip):
					moves.append(flip)
				continue
			if not colors_assigned or side < 0:
				continue
			if int(p.color) != side:
				continue
			for d in 4:
				var nx: int = x + dx[d]
				var ny: int = y + dy[d]
				if not board.is_in_bounds(nx, ny):
					continue
				var target: MangqiPiece = board.get_piece(nx, ny)
				if target == null:
					var m := MangqiMove.new(x, y, nx, ny)
					if is_legal(m):
						moves.append(m)
				elif target.is_on_board and target.is_revealed and int(target.color) != side:
					var cap := MangqiMove.new(x, y, nx, ny, false, true)
					if is_legal(cap):
						moves.append(cap)
	return moves

func advance_phase() -> void:
	phase = (int(phase) + 1) % 4

## PASS: if the side to move has zero legal actions on that half, skip to the next phase.
## Does not lose the game. Classic has no skip behaviour; this is four-mode only.
func resolve_passes() -> int:
	last_pass_count = 0
	if is_finished():
		return 0
	# Safety bound: at most 4 consecutive passes (full cycle).
	for _i in 4:
		if is_finished():
			break
		if not get_legal_moves().is_empty():
			break
		advance_phase()
		last_pass_count += 1
	return last_pass_count

func try_play_move(move: MangqiMove) -> bool:
	if not is_legal(move):
		return false
	if move.is_capture == false and not move.is_flip:
		var t: MangqiPiece = board.get_piece(move.to_x, move.to_y)
		if t != null and t.is_revealed and colors_assigned and int(t.color) != acting_color():
			move.is_capture = true
	var moving_side: int = acting_color()
	var was_capture := move.is_capture and not move.is_flip
	# Same chase observer as classic. One four-phase ply == one classic ply.
	# 單邊長捉亦計：不要求互追；對方只逃仍累積 streak（見 MangqiChaseDelay／FOUR_CHASE_ONESIDED）。
	if colors_assigned and moving_side >= 0 and chase_delay != null:
		var auto_warned := chase_delay.observe_before_move(board, move, moving_side)
		if auto_warned:
			_settle_chase_warning(moving_side, true)
	if move.is_flip and before_flip_hook.is_valid():
		before_flip_hook.call(move)
	board.apply_move(move)
	if not move.is_flip and is_river_step(move.from_x, move.to_x):
		var arrived: MangqiPiece = board.get_piece(move.to_x, move.to_y)
		if arrived != null:
			mark_piece_crossed(arrived.id)
	plies_played += 1
	# First flip sets colour: flip red → player is red; flip black → player is black.
	if plies_played == 1 and move.is_flip:
		var revealed: MangqiPiece = board.get_piece(move.from_x, move.from_y)
		if revealed == null:
			return false
		player_color = int(revealed.color)
		opponent_color = (
			MangqiPiece.ColorSide.BLACK
			if player_color == MangqiPiece.ColorSide.RED
			else MangqiPiece.ColorSide.RED
		)
		colors_assigned = true
	if draw_offer != null:
		draw_offer.on_move(was_capture)
		if draw_offer.should_force_draw():
			_forced_outcome = MangqiWinCondition.Outcome.DRAW
	if was_capture and chase_delay != null:
		chase_delay.clear_pursuit()
	if _forced_outcome == MangqiWinCondition.Outcome.NONE:
		var board_out := board_decisive_outcome(board)
		if board_out != MangqiWinCondition.Outcome.NONE:
			_forced_outcome = board_out
	if _forced_outcome != MangqiWinCondition.Outcome.NONE:
		return true
	advance_phase()
	resolve_passes()
	return true

func _settle_chase_warning(offending_side: int, already_counted: bool) -> void:
	if MangqiChaseDelay.CHASE_WARNINGS_PAUSED:
		return
	if _forced_outcome != MangqiWinCondition.Outcome.NONE:
		return
	if chase_delay == null:
		return
	if _chase_offender >= 0 and _chase_offender != offending_side:
		chase_delay.reset()
		already_counted = false
	_chase_offender = offending_side
	if not already_counted:
		chase_delay.add_warning()
	if chase_delay.is_lost_by_chase_delay():
		lost_by_chase = true
		_forced_outcome = (
			MangqiWinCondition.Outcome.BLACK_WIN
			if offending_side == MangqiPiece.ColorSide.RED
			else MangqiWinCondition.Outcome.RED_WIN
		)

func reject_draw() -> void:
	if draw_offer != null:
		draw_offer.on_reject()

func accept_draw() -> bool:
	if draw_offer == null:
		return false
	if draw_offer.should_force_draw() or draw_offer.can_offer_draw():
		_forced_outcome = MangqiWinCondition.Outcome.DRAW
		return true
	return false

func capture_undo_snapshot() -> Dictionary:
	return {
		"board": board.clone(),
		"phase": phase,
		"plies_played": plies_played,
		"colors_assigned": colors_assigned,
		"player_color": player_color,
		"opponent_color": opponent_color,
		"forced_outcome": _forced_outcome,
		"divider_label": divider_label,
		"last_pass_count": last_pass_count,
		"chase_offender": _chase_offender,
		"lost_by_chase": lost_by_chase,
		"chase": chase_delay.export_state() if chase_delay != null else {},
		"draw": draw_offer.export_state() if draw_offer != null else {},
		"crossed_ids": export_crossed_ids(),
	}

func restore_undo_snapshot(snap: Dictionary) -> void:
	if snap == null or snap.is_empty():
		return
	board = snap["board"]
	phase = int(snap["phase"])
	plies_played = int(snap["plies_played"])
	colors_assigned = bool(snap["colors_assigned"])
	player_color = int(snap["player_color"])
	opponent_color = int(snap["opponent_color"])
	_forced_outcome = int(snap["forced_outcome"])
	divider_label = str(snap.get("divider_label", divider_label))
	last_pass_count = int(snap.get("last_pass_count", 0))
	_chase_offender = int(snap.get("chase_offender", -1))
	lost_by_chase = bool(snap.get("lost_by_chase", false))
	if chase_delay == null:
		chase_delay = MangqiChaseDelay.new()
	chase_delay.import_state(snap.get("chase", {}))
	if draw_offer == null:
		draw_offer = MangqiDrawOffer.new()
	draw_offer.import_state(snap.get("draw", {}))
	import_crossed_ids(snap.get("crossed_ids", []))

func resign(resigning_is_player: bool) -> void:
	if _forced_outcome != MangqiWinCondition.Outcome.NONE:
		return
	if not colors_assigned:
		# Treat resigning player as red seat for outcome bookkeeping.
		_forced_outcome = (
			MangqiWinCondition.Outcome.BLACK_WIN
			if resigning_is_player
			else MangqiWinCondition.Outcome.RED_WIN
		)
		return
	var resigning_color: int = player_color if resigning_is_player else opponent_color
	_forced_outcome = MangqiWinCondition.on_resign(resigning_color as MangqiPiece.ColorSide)

func half_label(half: int = -1) -> String:
	if half < 0:
		half = current_half()
	return "左半" if half == Half.LEFT else "右半"

func phase_status_line(player_name: String = "你", opp_name: String = "對手") -> String:
	var who: String = player_name if current_actor_is_player() else opp_name
	return "輪到%s：%s" % [who, half_label()]
