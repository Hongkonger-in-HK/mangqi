## 4×4 stacked blind-chess board. Each cell is a stack bottom→top; max height 5.
class_name MangqiStackBoard
extends RefCounted

const WIDTH: int = 4
const HEIGHT: int = 4
const MAX_STACK: int = 5

## [x][y] -> Array of MangqiPiece (index 0 = bottom, last = top)
var _cells: Array = []

func _init() -> void:
	_cells.clear()
	for x in WIDTH:
		var col: Array = []
		col.resize(HEIGHT)
		for y in HEIGHT:
			col[y] = []
		_cells.append(col)

func is_in_bounds(x: int, y: int) -> bool:
	return x >= 0 and x < WIDTH and y >= 0 and y < HEIGHT

func stack_at(x: int, y: int) -> Array:
	if not is_in_bounds(x, y):
		return []
	return _cells[x][y]

func height_at(x: int, y: int) -> int:
	return stack_at(x, y).size()

func top_at(x: int, y: int) -> MangqiPiece:
	var st: Array = stack_at(x, y)
	if st.is_empty():
		return null
	return st[st.size() - 1] as MangqiPiece

func clear() -> void:
	for x in WIDTH:
		for y in HEIGHT:
			_cells[x][y] = []

## Classic 16+16 bag, all dark; fixed two layers (bottom 16 then top 16).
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
	for n in range(bag.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, n)
		var tmp = bag[n]
		bag[n] = bag[j]
		bag[j] = tmp
	var i: int = 0
	# Bottom layer
	for y in HEIGHT:
		for x in WIDTH:
			_cells[x][y].append(bag[i])
			i += 1
	# Top layer
	for y in HEIGHT:
		for x in WIDTH:
			_cells[x][y].append(bag[i])
			i += 1

func pop_top(x: int, y: int) -> MangqiPiece:
	var st: Array = stack_at(x, y)
	if st.is_empty():
		return null
	return st.pop_back() as MangqiPiece

func push_top(x: int, y: int, piece: MangqiPiece) -> bool:
	if not is_in_bounds(x, y) or piece == null:
		return false
	var st: Array = _cells[x][y]
	if st.size() >= MAX_STACK:
		return false
	st.append(piece)
	return true

## Remove the piece immediately under the top (same cell). Top stays.
func remove_below_top(x: int, y: int) -> MangqiPiece:
	if not is_in_bounds(x, y):
		return null
	var st: Array = _cells[x][y]
	if st.size() < 2:
		return null
	var idx: int = st.size() - 2
	var piece: MangqiPiece = st[idx] as MangqiPiece
	st.remove_at(idx)
	return piece

func piece_below_top(x: int, y: int) -> MangqiPiece:
	if not is_in_bounds(x, y):
		return null
	var st: Array = stack_at(x, y)
	if st.size() < 2:
		return null
	return st[st.size() - 2] as MangqiPiece

func count_pieces(color: MangqiPiece.ColorSide) -> int:
	var n := 0
	for x in WIDTH:
		for y in HEIGHT:
			for p in stack_at(x, y):
				var piece := p as MangqiPiece
				if piece != null and piece.is_on_board and piece.color == color:
					n += 1
	return n

func count_all_on_board() -> int:
	var n := 0
	for x in WIDTH:
		for y in HEIGHT:
			n += height_at(x, y)
	return n

static func are_adjacent(x1: int, y1: int, x2: int, y2: int) -> bool:
	return abs(x1 - x2) + abs(y1 - y2) == 1
