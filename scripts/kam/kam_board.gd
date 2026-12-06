## 冚棋 9×10 Xiangqi board. y=0 black back (top), y=9 red back (bottom).
class_name MangqiKamBoard
extends RefCounted

const W := 9
const H := 10

## cells[x][y] → MangqiKamPiece or null
var cells: Array = []

func _init() -> void:
	clear()

func clear() -> void:
	cells.clear()
	for x in W:
		var col: Array = []
		col.resize(H)
		for y in H:
			col[y] = null
		cells.append(col)

func is_in_bounds(x: int, y: int) -> bool:
	return x >= 0 and x < W and y >= 0 and y < H

func get_piece(x: int, y: int) -> MangqiKamPiece:
	if not is_in_bounds(x, y):
		return null
	return cells[x][y]

func set_piece(x: int, y: int, p: MangqiKamPiece) -> void:
	if is_in_bounds(x, y):
		cells[x][y] = p

func remove_piece(x: int, y: int) -> MangqiKamPiece:
	var p: MangqiKamPiece = get_piece(x, y)
	if p != null:
		cells[x][y] = null
	return p

func find_general(side: MangqiKamPiece.ColorSide) -> Vector2i:
	for x in W:
		for y in H:
			var p: MangqiKamPiece = cells[x][y]
			if p != null and p.color == side and p.type == MangqiKamPiece.Type.GENERAL and p.is_on_board:
				return Vector2i(x, y)
	return Vector2i(-1, -1)

func count_pieces(side: MangqiKamPiece.ColorSide) -> int:
	var n := 0
	for x in W:
		for y in H:
			var p: MangqiKamPiece = cells[x][y]
			if p != null and p.color == side and p.is_on_board:
				n += 1
	return n

## Standard opening non-general slots for a side (positions only).
static func standard_slots(side: MangqiKamPiece.ColorSide) -> Array:
	## Returns Array of { "x":int, "y":int, "type": MangqiKamPiece.Type }
	var out: Array = []
	if side == MangqiKamPiece.ColorSide.BLACK:
		# Back rank y=0: 車馬象士 (將) 士象馬車 — skip 將 at (4,0)
		var back_types := [
			MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.Type.HORSE,
			MangqiKamPiece.Type.ELEPHANT, MangqiKamPiece.Type.ADVISOR,
			MangqiKamPiece.Type.ADVISOR, MangqiKamPiece.Type.ELEPHANT,
			MangqiKamPiece.Type.HORSE, MangqiKamPiece.Type.CHARIOT,
		]
		var back_xs := [0, 1, 2, 3, 5, 6, 7, 8]
		for i in back_xs.size():
			out.append({"x": back_xs[i], "y": 0, "type": back_types[i]})
		out.append({"x": 1, "y": 2, "type": MangqiKamPiece.Type.CANNON})
		out.append({"x": 7, "y": 2, "type": MangqiKamPiece.Type.CANNON})
		for sx in [0, 2, 4, 6, 8]:
			out.append({"x": sx, "y": 3, "type": MangqiKamPiece.Type.SOLDIER})
	else:
		# Red back y=9
		var back_types2 := [
			MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.Type.HORSE,
			MangqiKamPiece.Type.ELEPHANT, MangqiKamPiece.Type.ADVISOR,
			MangqiKamPiece.Type.ADVISOR, MangqiKamPiece.Type.ELEPHANT,
			MangqiKamPiece.Type.HORSE, MangqiKamPiece.Type.CHARIOT,
		]
		var back_xs2 := [0, 1, 2, 3, 5, 6, 7, 8]
		for i in back_xs2.size():
			out.append({"x": back_xs2[i], "y": 9, "type": back_types2[i]})
		out.append({"x": 1, "y": 7, "type": MangqiKamPiece.Type.CANNON})
		out.append({"x": 7, "y": 7, "type": MangqiKamPiece.Type.CANNON})
		for sx in [0, 2, 4, 6, 8]:
			out.append({"x": sx, "y": 6, "type": MangqiKamPiece.Type.SOLDIER})
	return out

## Assumed identity for a square = standard opening piece type for that side on that square.
## Returns Type or -1 if not a standard non-empty opening square for that side (or is general square).
static func assumed_type_at(x: int, y: int, side: MangqiKamPiece.ColorSide) -> int:
	if side == MangqiKamPiece.ColorSide.BLACK:
		if y == 0 and x == 4:
			return MangqiKamPiece.Type.GENERAL
		if y == 0:
			match x:
				0, 8: return MangqiKamPiece.Type.CHARIOT
				1, 7: return MangqiKamPiece.Type.HORSE
				2, 6: return MangqiKamPiece.Type.ELEPHANT
				3, 5: return MangqiKamPiece.Type.ADVISOR
		if y == 2 and (x == 1 or x == 7):
			return MangqiKamPiece.Type.CANNON
		if y == 3 and x in [0, 2, 4, 6, 8]:
			return MangqiKamPiece.Type.SOLDIER
	else:
		if y == 9 and x == 4:
			return MangqiKamPiece.Type.GENERAL
		if y == 9:
			match x:
				0, 8: return MangqiKamPiece.Type.CHARIOT
				1, 7: return MangqiKamPiece.Type.HORSE
				2, 6: return MangqiKamPiece.Type.ELEPHANT
				3, 5: return MangqiKamPiece.Type.ADVISOR
		if y == 7 and (x == 1 or x == 7):
			return MangqiKamPiece.Type.CANNON
		if y == 6 and x in [0, 2, 4, 6, 8]:
			return MangqiKamPiece.Type.SOLDIER
	return -1

static func in_palace(x: int, y: int, side: MangqiKamPiece.ColorSide) -> bool:
	if x < 3 or x > 5:
		return false
	if side == MangqiKamPiece.ColorSide.BLACK:
		return y >= 0 and y <= 2
	return y >= 7 and y <= 9

static func crossed_river(y: int, side: MangqiKamPiece.ColorSide) -> bool:
	## Red advances toward y=0; crossed when y <= 4. Black toward y=9; crossed when y >= 5.
	if side == MangqiKamPiece.ColorSide.RED:
		return y <= 4
	return y >= 5

static func on_own_half(y: int, side: MangqiKamPiece.ColorSide) -> bool:
	## For dark elephant river limit: red own half y>=5, black y<=4.
	if side == MangqiKamPiece.ColorSide.RED:
		return y >= 5
	return y <= 4

func setup_initial(rng: RandomNumberGenerator) -> void:
	clear()
	MangqiKamPiece.reset_id_counter()
	# Generals revealed
	var bg := MangqiKamPiece.new(MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true)
	bg.start_x = 4
	bg.start_y = 0
	set_piece(4, 0, bg)
	var rg := MangqiKamPiece.new(MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true)
	rg.start_x = 4
	rg.start_y = 9
	set_piece(4, 9, rg)
	_shuffle_side(MangqiKamPiece.ColorSide.BLACK, rng)
	_shuffle_side(MangqiKamPiece.ColorSide.RED, rng)

func _shuffle_side(side: MangqiKamPiece.ColorSide, rng: RandomNumberGenerator) -> void:
	var slots: Array = standard_slots(side)
	var bag: Array = []
	for s in slots:
		bag.append(s["type"])
	# Fisher–Yates
	for i in range(bag.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = bag[i]
		bag[i] = bag[j]
		bag[j] = tmp
	for i in slots.size():
		var slot: Dictionary = slots[i]
		var p := MangqiKamPiece.new(bag[i] as MangqiKamPiece.Type, side, false)
		p.start_x = int(slot["x"])
		p.start_y = int(slot["y"])
		set_piece(int(slot["x"]), int(slot["y"]), p)

## Effective type for movement / attack: assumed if dark, real if revealed.
func effective_type(p: MangqiKamPiece, at_x: int = -1, at_y: int = -1) -> int:
	if p == null:
		return -1
	if p.is_revealed:
		return p.type
	var ax := at_x if at_x >= 0 else p.start_x
	var ay := at_y if at_y >= 0 else p.start_y
	# Dark piece always uses current square's assumed identity for THIS side.
	# After first move it reveals, so while dark it is still on start square.
	var assumed := assumed_type_at(ax, ay, p.color)
	if assumed < 0:
		# Fallback: start square
		assumed = assumed_type_at(p.start_x, p.start_y, p.color)
	return assumed
