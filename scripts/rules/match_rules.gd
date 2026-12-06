## Match coordinator: board + validator + win + draw offer + chase delay.
## Jacky 執色：先行者翻開何色即執何色；首翻後換手（對手色）。首翻前顏色未指派。
## Port of Unity Mangqi.Rules.MatchRules (chase/draw included).
class_name MangqiMatchRules
extends RefCounted

var board: MangqiBoard
## 首翻前無座位意義；首翻後為對手色（先行者已走完）。
var side_to_move: MangqiPiece.ColorSide = MangqiPiece.ColorSide.RED
var move_validator: MangqiMoveValidator
var draw_offer: MangqiDrawOffer
var chase_delay: MangqiChaseDelay
var plies_played: int = 0
var colors_assigned: bool = false
## 首翻後：先行者所執之色；首翻前為 -1。
var first_mover_color: int = -1
var _forced_outcome: int = MangqiWinCondition.Outcome.NONE
## 目前追遲警告方；無則 -1。
var _chase_offender: int = -1
## 是否因長捉判負（供 UI 顯示「長捉落敗」）。
var lost_by_chase: bool = false
## Optional Callable(move) invoked after a flip is legal, before it is revealed.
var before_flip_hook: Callable = Callable()

func _init() -> void:
	board = MangqiBoard.new()
	move_validator = MangqiMoveValidator.new()
	draw_offer = MangqiDrawOffer.new()
	chase_delay = MangqiChaseDelay.new()
	side_to_move = MangqiPiece.ColorSide.RED
	colors_assigned = false
	first_mover_color = -1
	_chase_offender = -1
	lost_by_chase = false

func start_new_match(rng: RandomNumberGenerator = null) -> void:
	board.setup_initial(rng)
	side_to_move = MangqiPiece.ColorSide.RED
	draw_offer = MangqiDrawOffer.new()
	chase_delay = MangqiChaseDelay.new()
	_forced_outcome = MangqiWinCondition.Outcome.NONE
	_chase_offender = -1
	lost_by_chase = false
	plies_played = 0
	colors_assigned = false
	first_mover_color = -1

func get_outcome() -> int:
	if _forced_outcome != MangqiWinCondition.Outcome.NONE:
		return _forced_outcome
	if draw_offer.should_force_draw():
		return MangqiWinCondition.Outcome.DRAW
	return MangqiWinCondition.evaluate(board)

func try_play_move(move: MangqiMove) -> bool:
	if _forced_outcome != MangqiWinCondition.Outcome.NONE:
		return false
	if get_outcome() != MangqiWinCondition.Outcome.NONE:
		return false
	if move == null:
		return false
	# First move must be a flip
	if plies_played == 0 and not move.is_flip:
		return false
	var moving_side: MangqiPiece.ColorSide = side_to_move
	if not move.is_flip:
		if not colors_assigned:
			return false
		var target: MangqiPiece = board.get_piece(move.to_x, move.to_y)
		if target != null and target.is_revealed and target.color != side_to_move:
			move.is_capture = true
	if not move_validator.is_legal(board, move, side_to_move):
		return false

	var was_capture := move.is_capture and not move.is_flip

	# 追遲自動偵測（套用前觀測）— 首翻前無明棋追遲
	if colors_assigned:
		var auto_warned := chase_delay.observe_before_move(board, move, moving_side)
		if auto_warned:
			_settle_chase_warning(moving_side, true)

	if move.is_flip and before_flip_hook.is_valid():
		before_flip_hook.call(move)
	board.apply_move(move)
	plies_played += 1
	draw_offer.on_move(was_capture)

	if draw_offer.should_force_draw():
		_forced_outcome = MangqiWinCondition.Outcome.DRAW

	# 吃子中斷本段連追（只清 streak，保留累計警告次數）
	if was_capture:
		chase_delay.clear_pursuit()

	if _forced_outcome == MangqiWinCondition.Outcome.NONE:
		var board_out := MangqiWinCondition.evaluate(board)
		if board_out != MangqiWinCondition.Outcome.NONE:
			_forced_outcome = board_out

	# Jacky：首翻定色；先行者走完 → 對手色
	if plies_played == 1 and move.is_flip:
		var revealed: MangqiPiece = board.get_piece(move.from_x, move.from_y)
		if revealed == null:
			return false
		first_mover_color = revealed.color
		colors_assigned = true
		side_to_move = _opposite(revealed.color)
		return true
	side_to_move = _opposite(side_to_move)
	return true

func warn_chase_delay(offending_side: MangqiPiece.ColorSide) -> void:
	_settle_chase_warning(offending_side, false)

func _settle_chase_warning(offending_side: int, already_counted: bool) -> void:
	if MangqiChaseDelay.CHASE_WARNINGS_PAUSED:
		return
	if _forced_outcome != MangqiWinCondition.Outcome.NONE:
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

func resign(resigning: MangqiPiece.ColorSide) -> void:
	if _forced_outcome != MangqiWinCondition.Outcome.NONE:
		return
	_forced_outcome = MangqiWinCondition.on_resign(resigning)

func reject_draw() -> void:
	draw_offer.on_reject()

func accept_draw() -> bool:
	if draw_offer.should_force_draw() or draw_offer.can_offer_draw():
		_forced_outcome = MangqiWinCondition.Outcome.DRAW
		return true
	return false

func get_legal_moves() -> Array:
	var moves: Array = move_validator.get_legal_moves(board, side_to_move)
	if plies_played == 0:
		var flips: Array = []
		for m in moves:
			if m.is_flip:
				flips.append(m)
		return flips
	return moves

func _opposite(c: MangqiPiece.ColorSide) -> MangqiPiece.ColorSide:
	return (
		MangqiPiece.ColorSide.BLACK
		if c == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)

func capture_undo_snapshot() -> Dictionary:
	return {
		"board": board.clone(),
		"side_to_move": int(side_to_move),
		"plies_played": plies_played,
		"colors_assigned": colors_assigned,
		"first_mover_color": first_mover_color,
		"forced_outcome": _forced_outcome,
		"chase_offender": _chase_offender,
		"lost_by_chase": lost_by_chase,
		"chase": chase_delay.export_state(),
		"draw": draw_offer.export_state(),
	}

func restore_undo_snapshot(snap: Dictionary) -> void:
	if snap == null or snap.is_empty():
		return
	board = snap["board"]
	side_to_move = int(snap["side_to_move"]) as MangqiPiece.ColorSide
	plies_played = int(snap["plies_played"])
	colors_assigned = bool(snap["colors_assigned"])
	first_mover_color = int(snap["first_mover_color"])
	_forced_outcome = int(snap["forced_outcome"])
	_chase_offender = int(snap["chase_offender"])
	lost_by_chase = bool(snap.get("lost_by_chase", false))
	chase_delay.import_state(snap["chase"])
	draw_offer.import_state(snap["draw"])
