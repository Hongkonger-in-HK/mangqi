## Captured roster under the board — two rows per colour, red left / black right.
## Each side: 2×8 = 16, sorted by rank. Captured slots show a red cross.
## Classic and four share this control; keep compact so it does not cover the board.
class_name MangqiCapturedTray
extends Control

const PIECE_ART_DIR := "res://assets/pieces/lishu/"
## Rank high→low (將＞車＞馬＞炮＞士＞象＞卒).
const RANK_ORDER: Array = [
	MangqiPiece.Type.GENERAL,
	MangqiPiece.Type.CHARIOT,
	MangqiPiece.Type.HORSE,
	MangqiPiece.Type.CANNON,
	MangqiPiece.Type.ADVISOR,
	MangqiPiece.Type.ELEPHANT,
	MangqiPiece.Type.SOLDIER,
]
const ROSTER_COUNTS := {
	MangqiPiece.Type.GENERAL: 1,
	MangqiPiece.Type.CHARIOT: 2,
	MangqiPiece.Type.HORSE: 2,
	MangqiPiece.Type.CANNON: 2,
	MangqiPiece.Type.ADVISOR: 2,
	MangqiPiece.Type.ELEPHANT: 2,
	MangqiPiece.Type.SOLDIER: 5,
}

## Compact discs so two rows fit under the board without crowding it.
const SLOT := 28.0
const GAP := 2.0
const ROW_GAP := 2.0
const COLS_PER_SIDE := 8
const ROWS_PER_SIDE := 2
## Horizontal gap between red block and black block (around the midline).
const MID_GAP := 16.0

var _tex_cache: Dictionary = {}
## Flat list: red 16 (row-major) then black 16 (row-major).
var _slots: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, ROWS_PER_SIDE * SLOT + (ROWS_PER_SIDE - 1) * ROW_GAP + 4)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_build_slots()
	_layout_slots()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_slots()

func sync_from_board(board: MangqiBoard) -> void:
	if board == null:
		for s in _slots:
			_set_crossed(s, false)
		return
	var alive := {}
	for color in [MangqiPiece.ColorSide.RED, MangqiPiece.ColorSide.BLACK]:
		alive[color] = {}
		for t in RANK_ORDER:
			alive[color][t] = 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				continue
			alive[p.color][p.type] = int(alive[p.color][p.type]) + 1
	var seen := {}
	for s in _slots:
		var key := "%d_%d" % [int(s["color"]), int(s["type"])]
		var idx: int = int(seen.get(key, 0))
		seen[key] = idx + 1
		var total: int = int(ROSTER_COUNTS[s["type"]])
		var on: int = int(alive[s["color"]][s["type"]])
		var captured_n: int = maxi(0, total - on)
		_set_crossed(s, idx < captured_n)

func _build_slots() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_slots.clear()
	for color in [MangqiPiece.ColorSide.RED, MangqiPiece.ColorSide.BLACK]:
		var flat: Array = []
		for t in RANK_ORDER:
			var n: int = int(ROSTER_COUNTS[t])
			for i in n:
				flat.append({"type": t, "index": i})
		# flat.size() == 16; place row-major into 2×8
		for row in ROWS_PER_SIDE:
			for col in COLS_PER_SIDE:
				var fi: int = row * COLS_PER_SIDE + col
				var meta: Dictionary = flat[fi]
				var wrap := Control.new()
				wrap.custom_minimum_size = Vector2(SLOT, SLOT)
				wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(wrap)
				var art := TextureRect.new()
				art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				art.mouse_filter = Control.MOUSE_FILTER_IGNORE
				art.texture = _load_tex(_face_path(color, int(meta["type"])))
				wrap.add_child(art)
				var x_mark := Label.new()
				x_mark.text = "✕"
				x_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				x_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				x_mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				x_mark.add_theme_font_size_override("font_size", 18)
				x_mark.add_theme_color_override("font_color", Color(0.92, 0.18, 0.16, 0.95))
				x_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
				x_mark.visible = false
				wrap.add_child(x_mark)
				_slots.append({
					"color": color,
					"type": meta["type"],
					"index": meta["index"],
					"row": row,
					"col": col,
					"wrap": wrap,
					"art": art,
					"cross": x_mark,
				})

func _layout_slots() -> void:
	if _slots.is_empty():
		return
	# One side width: 8 slots + 7 gaps
	var side_w: float = COLS_PER_SIDE * SLOT + (COLS_PER_SIDE - 1) * GAP
	var block_h: float = ROWS_PER_SIDE * SLOT + (ROWS_PER_SIDE - 1) * ROW_GAP
	var total_w: float = side_w * 2.0 + MID_GAP
	var origin_x: float = maxf(0.0, (size.x - total_w) * 0.5)
	var origin_y: float = maxf(0.0, (size.y - block_h) * 0.5)
	var mid_x: float = origin_x + side_w + MID_GAP * 0.5

	for s in _slots:
		var wrap: Control = s["wrap"]
		var row: int = int(s["row"])
		var col: int = int(s["col"])
		var is_red: bool = int(s["color"]) == MangqiPiece.ColorSide.RED
		var block_x: float = origin_x if is_red else (origin_x + side_w + MID_GAP)
		var x: float = block_x + float(col) * (SLOT + GAP)
		var y: float = origin_y + float(row) * (SLOT + ROW_GAP)
		wrap.position = Vector2(x, y)
		wrap.size = Vector2(SLOT, SLOT)
		# Stash layout metrics for smoke / debug.
		s["layout_x"] = x
		s["layout_y"] = y
		s["mid_x"] = mid_x
		s["side_w"] = side_w
		s["origin_x"] = origin_x

func _set_crossed(slot: Dictionary, crossed: bool) -> void:
	var art: TextureRect = slot["art"]
	var cross: Label = slot["cross"]
	if crossed:
		art.modulate = Color(0.55, 0.55, 0.55, 0.85)
		cross.visible = true
	else:
		art.modulate = Color.WHITE
		cross.visible = false

func _face_path(color: int, t: int) -> String:
	var side := "red" if color == MangqiPiece.ColorSide.RED else "black"
	var kind := "zu"
	match t:
		MangqiPiece.Type.GENERAL:
			kind = "shi" if color == MangqiPiece.ColorSide.RED else "jiang"
		MangqiPiece.Type.ADVISOR:
			kind = "shi-advisor" if color == MangqiPiece.ColorSide.RED else "shi"
		MangqiPiece.Type.CHARIOT:
			kind = "ju"
		MangqiPiece.Type.HORSE:
			kind = "ma"
		MangqiPiece.Type.CANNON:
			kind = "pao"
		MangqiPiece.Type.ELEPHANT:
			kind = "xiang"
		MangqiPiece.Type.SOLDIER:
			kind = "bing" if color == MangqiPiece.ColorSide.RED else "zu"
	var path := "%s%s-%s.png" % [PIECE_ART_DIR, side, kind]
	if kind == "bing" and not ResourceLoader.exists(path) and not FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		path = "%s%s-zu.png" % [PIECE_ART_DIR, side]
	return path

func _load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			_tex_cache[path] = res
			return res as Texture2D
	var img := Image.new()
	var err := img.load(ProjectSettings.globalize_path(path))
	if err == OK:
		var tex := ImageTexture.create_from_image(img)
		_tex_cache[path] = tex
		return tex
	return null
