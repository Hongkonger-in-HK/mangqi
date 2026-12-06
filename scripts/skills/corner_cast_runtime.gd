## Per-match 四角投能. Active skills are real (not stubs).
class_name MangqiCornerCastRuntime
extends RefCounted

## 樂天：己方大子（將／車／馬）在熱格的抽樣權重。1.0 = 自然。
const MAJOR_FLIP_WEIGHT := 2.0

var character_id: int = MangqiCornerCast.DEFAULT_ID
var peek_uses_left: int = 0
var undo_uses_left: int = 0
## Vector2i of the marked dark chariot, or null.
var peeked_cell = null
var last_stub_message: String = ""
## True when the latest flip ran 樂天 weighted sampling.
var last_flip_weighted: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func reset_for_match(id: int) -> void:
	character_id = id if MangqiCornerCast.is_valid_id(id) else MangqiCornerCast.DEFAULT_ID
	var e: Dictionary = MangqiCornerCast.entry(character_id)
	peek_uses_left = 0
	undo_uses_left = 0
	peeked_cell = null
	last_stub_message = ""
	last_flip_weighted = false
	_rng.randomize()
	match character_id:
		MangqiCornerCast.Id.AJI:
			peek_uses_left = int(e.get("uses_per_match", 1))
		MangqiCornerCast.Id.LONGGE:
			undo_uses_left = int(e.get("uses_per_match", 1))
		_:
			pass

func has_active_skill() -> bool:
	return character_id == MangqiCornerCast.Id.AJI or character_id == MangqiCornerCast.Id.LONGGE

func skill_button_label() -> String:
	match character_id:
		MangqiCornerCast.Id.AJI:
			return "窺車（%d）" % peek_uses_left
		MangqiCornerCast.Id.LONGGE:
			return "回棋（%d）" % undo_uses_left
		MangqiCornerCast.Id.LETIAN:
			return "樂天·被動"
		_:
			return "無技能"

static func is_major_type(t: int) -> bool:
	return (
		t == MangqiPiece.Type.GENERAL
		or t == MangqiPiece.Type.CHARIOT
		or t == MangqiPiece.Type.HORSE
	)

## 阿雞：每局一次，標出一隻仍為暗棋的車。不翻開、不耗在沒有暗車時。
func try_peek_hidden_chariot(board, half_min_x: int = -1, half_max_x: int = -1) -> Dictionary:
	if character_id != MangqiCornerCast.Id.AJI:
		last_stub_message = "僅阿雞可窺車"
		return {"ok": false, "reason": last_stub_message}
	if peek_uses_left <= 0:
		last_stub_message = "本局窺車已用完"
		return {"ok": false, "reason": last_stub_message}
	var cells: Array = _hidden_chariot_cells(board, half_min_x, half_max_x)
	if cells.is_empty():
		last_stub_message = "盤上已無暗車"
		return {"ok": false, "reason": last_stub_message}
	var pick: Vector2i = cells[_rng.randi_range(0, cells.size() - 1)]
	peek_uses_left -= 1
	peeked_cell = pick
	last_stub_message = "暗車已標（僅你可見）"
	return {
		"ok": true,
		"stub": false,
		"cell": pick,
		"message": last_stub_message,
	}

func _hidden_chariot_cells(board, half_min_x: int = -1, half_max_x: int = -1) -> Array:
	var cells: Array = []
	if board == null:
		return cells
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			if half_min_x >= 0 and (x < half_min_x or x > half_max_x):
				continue
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or p.is_revealed:
				continue
			if p.type != MangqiPiece.Type.CHARIOT:
				continue
			cells.append(Vector2i(x, y))
	return cells

## 阿隆哥：每局一次。對方未動只回自己剛走的走／吃。
## 對方已行棋（移或吃）則只回剛剛這一組（對方退一步、自己退一步），不能再往前回。
## 對方這步是翻，或自己這步是翻（含定色）→ 整次拒絕、不耗次數。成功由 UI 停掉待執行的 AI。
func try_undo_one_ply(session) -> Dictionary:
	if character_id != MangqiCornerCast.Id.LONGGE:
		last_stub_message = "僅阿隆哥可回棋"
		return {"ok": false, "reason": last_stub_message}
	if undo_uses_left <= 0:
		last_stub_message = "本局回棋已用完"
		return {"ok": false, "reason": last_stub_message}
	if session == null or not session.has_method("skill_undo_block_reason"):
		last_stub_message = "沒有可回的一手"
		return {"ok": false, "reason": last_stub_message}
	var block: String = str(session.skill_undo_block_reason(self))
	if block != "":
		last_stub_message = block
		return {"ok": false, "reason": block}
	var plies: int = int(session.undo_last_owned_ply(self))
	if plies <= 0:
		last_stub_message = "沒有可回的一手"
		return {"ok": false, "reason": last_stub_message}
	undo_uses_left -= 1
	peeked_cell = null
	last_stub_message = "已回剛剛這一組" if plies >= 2 else "已回棋一步"
	return {"ok": true, "stub": false, "message": last_stub_message, "plies": plies}

## Weight for a cell during 樂天 sampling. `piece` may be MangqiPiece (its color is 己方) or an int color.
func flip_weight_bias_for_cell(board, x: int, y: int, piece = null) -> float:
	if character_id != MangqiCornerCast.Id.LETIAN:
		return 1.0
	if board == null:
		return 1.0
	var own := _own_color_from(piece)
	if own < 0:
		return 1.0
	if _is_hot_cell(board, x, y, own):
		return MAJOR_FLIP_WEIGHT
	return 1.0

## If (x,y) is orthogonally beside an enemy revealed 將／車／馬, redraw the hidden piece
## there from the remaining dark pool with friendly majors at MAJOR_FLIP_WEIGHT.
## Returns true when the weighted draw actually ran.
func apply_major_flip_bias(board, x: int, y: int, own_color: int, rng: RandomNumberGenerator = null, half_min_x: int = -1, half_max_x: int = -1) -> bool:
	if character_id != MangqiCornerCast.Id.LETIAN:
		return false
	if board == null or own_color < 0:
		return false
	if not board.is_in_bounds(x, y):
		return false
	var here: MangqiPiece = board.get_piece(x, y)
	if here == null or not here.is_on_board or here.is_revealed:
		return false
	if not _is_hot_cell(board, x, y, own_color):
		return false
	var entries: Array = []
	var total := 0.0
	for cx in MangqiBoard.WIDTH:
		for cy in MangqiBoard.HEIGHT:
			if half_min_x >= 0 and (cx < half_min_x or cx > half_max_x):
				continue
			var p: MangqiPiece = board.get_piece(cx, cy)
			if p == null or not p.is_on_board or p.is_revealed:
				continue
			var w := 1.0
			if p.color == own_color and is_major_type(p.type):
				w = MAJOR_FLIP_WEIGHT
			entries.append({"x": cx, "y": cy, "w": w})
			total += w
	if entries.is_empty() or total <= 0.0:
		return false
	var roll := 0.0
	if rng != null:
		roll = rng.randf() * total
	else:
		roll = _rng.randf() * total
	var acc := 0.0
	var pick: Dictionary = entries[entries.size() - 1]
	for e in entries:
		acc += float(e["w"])
		if roll < acc:
			pick = e
			break
	var px: int = int(pick["x"])
	var py: int = int(pick["y"])
	if px != x or py != y:
		var donor: MangqiPiece = board.get_piece(px, py)
		board.set_piece(x, y, donor)
		board.set_piece(px, py, here)
	return true

func _own_color_from(piece) -> int:
	if piece is MangqiPiece:
		return (piece as MangqiPiece).color
	if piece is int:
		return piece
	if piece is float:
		return int(piece)
	return -1

func _is_hot_cell(board, x: int, y: int, own_color: int) -> bool:
	var dirs := [[1, 0], [-1, 0], [0, 1], [0, -1]]
	for d in dirs:
		var nx: int = x + int(d[0])
		var ny: int = y + int(d[1])
		if not board.is_in_bounds(nx, ny):
			continue
		var n: MangqiPiece = board.get_piece(nx, ny)
		if n == null or not n.is_on_board or not n.is_revealed:
			continue
		if n.color == own_color:
			continue
		if is_major_type(n.type):
			return true
	return false
