## Legal flips / adjacent moves / adjacent captures (no eating dark).
class_name MangqiMoveValidator
extends RefCounted

func is_legal(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if board == null or move == null:
		return false
	if not board.is_in_bounds(move.from_x, move.from_y) or not board.is_in_bounds(move.to_x, move.to_y):
		return false
	if move.is_flip:
		if move.from_x != move.to_x or move.from_y != move.to_y:
			return false
		var dark: MangqiPiece = board.get_piece(move.from_x, move.from_y)
		return dark != null and dark.is_on_board and not dark.is_revealed
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover == null or not mover.is_on_board or not mover.is_revealed:
		return false
	if mover.color != side:
		return false
	if not MangqiBoard.are_adjacent(move.from_x, move.from_y, move.to_x, move.to_y):
		return false
	var target: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	if target == null:
		return not move.is_capture
	if not target.is_on_board or not target.is_revealed:
		return false
	if target.color == side:
		return false
	if not MangqiCaptureRules.can_capture(mover, target):
		return false
	return true

func get_legal_moves(board: MangqiBoard, side: MangqiPiece.ColorSide) -> Array:
	var moves: Array = []
	if board == null:
		return moves
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				continue
			if not p.is_revealed:
				var flip := MangqiMove.new(x, y, x, y, true)
				if is_legal(board, flip, side):
					moves.append(flip)
				continue
			if p.color != side:
				continue
			for d in 4:
				var nx: int = x + dx[d]
				var ny: int = y + dy[d]
				if not board.is_in_bounds(nx, ny):
					continue
				var target: MangqiPiece = board.get_piece(nx, ny)
				if target == null:
					var m := MangqiMove.new(x, y, nx, ny)
					if is_legal(board, m, side):
						moves.append(m)
				elif target.is_on_board and target.is_revealed and target.color != side:
					var cap := MangqiMove.new(x, y, nx, ny, false, true)
					if is_legal(board, cap, side):
						moves.append(cap)
	return moves
