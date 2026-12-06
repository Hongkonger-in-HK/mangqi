## 4×8 dark-chess board. Width=8 cols, Height=4 rows.
class_name MangqiBoard
extends RefCounted

const WIDTH: int = 8
const HEIGHT: int = 4

var _cells: Array = []  # [x][y] -> MangqiPiece or null

func _init() -> void:
	_cells.clear()
	for x in WIDTH:
		var col: Array = []
		col.resize(HEIGHT)
		for y in HEIGHT:
			col[y] = null
		_cells.append(col)

func is_in_bounds(x: int, y: int) -> bool:
	return x >= 0 and x < WIDTH and y >= 0 and y < HEIGHT

func get_piece(x: int, y: int) -> MangqiPiece:
	if not is_in_bounds(x, y):
		return null
	return _cells[x][y]

func set_piece(x: int, y: int, piece: MangqiPiece) -> void:
	if not is_in_bounds(x, y):
		push_error("coords out of bounds")
		return
	_cells[x][y] = piece

func clear() -> void:
	for x in WIDTH:
		for y in HEIGHT:
			_cells[x][y] = null

## Per side: 將1 士2 象2 馬2 車2 炮2 卒5 = 16; all dark, shuffled.
func setup_initial(rng: RandomNumberGenerator = null) -> void:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	clear()
	MangqiPiece.reset_id_counter()
	var bag: Array = []
	for color in [MangqiPiece.ColorSide.RED, MangqiPiece.ColorSide.BLACK]:
		bag.append(MangqiPiece.new(MangqiPiece.Type.GENERAL, color, false))
		for _i in 2:
			bag.append(MangqiPiece.new(MangqiPiece.Type.ADVISOR, color, false))
		for _i in 2:
			bag.append(MangqiPiece.new(MangqiPiece.Type.ELEPHANT, color, false))
		for _i in 2:
			bag.append(MangqiPiece.new(MangqiPiece.Type.HORSE, color, false))
		for _i in 2:
			bag.append(MangqiPiece.new(MangqiPiece.Type.CHARIOT, color, false))
		for _i in 2:
			bag.append(MangqiPiece.new(MangqiPiece.Type.CANNON, color, false))
		for _i in 5:
			bag.append(MangqiPiece.new(MangqiPiece.Type.SOLDIER, color, false))
	# Fisher–Yates
	for n in range(bag.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, n)
		var tmp = bag[n]
		bag[n] = bag[j]
		bag[j] = tmp
	var i: int = 0
	for y in HEIGHT:
		for x in WIDTH:
			_cells[x][y] = bag[i]
			i += 1

func apply_move(move: MangqiMove) -> void:
	if move == null:
		return
	if move.is_flip:
		var p: MangqiPiece = get_piece(move.from_x, move.from_y)
		if p != null:
			p.is_revealed = true
		return
	var mover: MangqiPiece = get_piece(move.from_x, move.from_y)
	if mover == null:
		return
	var target: MangqiPiece = get_piece(move.to_x, move.to_y)
	if move.is_capture or target != null:
		if target != null:
			target.is_on_board = false
		_cells[move.to_x][move.to_y] = mover
		_cells[move.from_x][move.from_y] = null
		return
	_cells[move.to_x][move.to_y] = mover
	_cells[move.from_x][move.from_y] = null

func count_revealed() -> int:
	var n := 0
	for x in WIDTH:
		for y in HEIGHT:
			var p: MangqiPiece = _cells[x][y]
			if p != null and p.is_on_board and p.is_revealed:
				n += 1
	return n

func count_pieces(color: MangqiPiece.ColorSide) -> int:
	var count: int = 0
	for x in WIDTH:
		for y in HEIGHT:
			var p: MangqiPiece = _cells[x][y]
			if p != null and p.is_on_board and p.color == color:
				count += 1
	return count

func has_general(color: MangqiPiece.ColorSide) -> bool:
	for x in WIDTH:
		for y in HEIGHT:
			var p: MangqiPiece = _cells[x][y]
			if p != null and p.is_on_board and p.color == color and p.type == MangqiPiece.Type.GENERAL:
				return true
	return false

func clone() -> MangqiBoard:
	var copy := MangqiBoard.new()
	for x in WIDTH:
		for y in HEIGHT:
			var p: MangqiPiece = _cells[x][y]
			if p == null:
				continue
			var np := MangqiPiece.new(p.type, p.color, p.is_revealed)
			np.is_on_board = p.is_on_board
			# preserve id for chase (not used in prototype AI)
			np.id = p.id
			copy._cells[x][y] = np
	return copy

static func are_adjacent(x1: int, y1: int, x2: int, y2: int) -> bool:
	return abs(x1 - x2) + abs(y1 - y2) == 1
