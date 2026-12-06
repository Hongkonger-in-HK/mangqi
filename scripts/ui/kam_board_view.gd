## 冚棋：Jacky 淺木圓角象棋盤＋經典隸書圓棋，子落 9×10 交叉點。
## 不要再疊程式格線或「楚河／漢界」文字。棋子只引用 res://assets/pieces/lishu/，不改檔。
class_name MangqiKamBoardView
extends Control

signal cell_clicked(x: int, y: int)

const PIECE_ART_DIR := "res://assets/pieces/lishu/"
const TEX_BOARD := "res://assets/kam/board/board_xiangqi_jacky_20261121.png"
const TEX_BOARD_LAYOUT := "res://assets/kam/board/board_xiangqi_layout.json"
const DRAW_PROGRAMMATIC_GRID := false
const DRAW_RIVER_TEXT := false
## Piece radius as a fraction of the smaller neighbour spacing.
const PIECE_RADIUS_FRAC := 0.38

var board: MangqiKamBoard = null
var _selected: Vector2i = Vector2i(-1, -1)
var _highlights: Array = []  # Vector2i
var _pad := 8.0
var _font: Font
var _tex_cache: Dictionary = {}
var _tex_board: Texture2D = null
var _tex_w: float = 1702.0
var _tex_h: float = 2299.0
var _grid_x: Array = [89.0, 276.0, 466.0, 659.0, 851.0, 1039.0, 1230.0, 1420.0, 1613.0]
var _grid_y: Array = [75.0, 311.0, 551.0, 795.0, 1027.0, 1255.0, 1495.0, 1734.0, 1979.0, 2198.0]

func _ready() -> void:
	_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_board_art()
	resized.connect(queue_redraw)
	gui_input.connect(_on_gui_input)

func _load_board_art() -> void:
	_load_layout()
	_tex_board = _load_tex(TEX_BOARD)
	if _tex_board != null:
		_tex_w = float(_tex_board.get_width())
		_tex_h = float(_tex_board.get_height())
	else:
		push_warning("MangqiKamBoardView: missing board art %s" % TEX_BOARD)

func _load_layout() -> void:
	var path := TEX_BOARD_LAYOUT
	if not ResourceLoader.exists(path) and not FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		push_warning("MangqiKamBoardView: missing layout %s, using baked defaults" % path)
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		# Packed JSON may need a globalized / fallback read.
		f = FileAccess.open(ProjectSettings.globalize_path(path), FileAccess.READ)
	if f == null:
		push_warning("MangqiKamBoardView: cannot open layout %s" % path)
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("MangqiKamBoardView: invalid layout JSON")
		return
	var d: Dictionary = parsed
	if d.has("texture_width"):
		_tex_w = float(d["texture_width"])
	if d.has("texture_height"):
		_tex_h = float(d["texture_height"])
	if d.has("grid_x_px"):
		_grid_x = []
		for v in d["grid_x_px"]:
			_grid_x.append(float(v))
	if d.has("grid_y_px"):
		_grid_y = []
		for v in d["grid_y_px"]:
			_grid_y.append(float(v))

func set_board(b: MangqiKamBoard) -> void:
	board = b
	queue_redraw()

func set_selected(s: Vector2i) -> void:
	_selected = s
	queue_redraw()

func set_highlights(h: Array) -> void:
	_highlights = h
	queue_redraw()

func refresh() -> void:
	queue_redraw()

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
	push_warning("MangqiKamBoardView: missing art %s" % path)
	_tex_cache[path] = null
	return null

## Same mapping as MangqiBoard2DView._face_path (red general → red-shi.png).
func _face_path(p: MangqiKamPiece) -> String:
	var side := "red" if p.color == MangqiKamPiece.ColorSide.RED else "black"
	var kind := ""
	match p.type:
		MangqiKamPiece.Type.GENERAL:
			# Red king painted 帥 (red-shi.png). Black king 將 (black-jiang.png).
			kind = "shi" if p.color == MangqiKamPiece.ColorSide.RED else "jiang"
		MangqiKamPiece.Type.ADVISOR:
			kind = "shi-advisor" if p.color == MangqiKamPiece.ColorSide.RED else "shi"
		MangqiKamPiece.Type.CHARIOT:
			kind = "ju"
		MangqiKamPiece.Type.HORSE:
			kind = "ma"
		MangqiKamPiece.Type.CANNON:
			kind = "pao"
		MangqiKamPiece.Type.ELEPHANT:
			kind = "xiang"
		MangqiKamPiece.Type.SOLDIER:
			# Align art to red-bing; kam rules already display 兵／卒 — do not change rules.
			kind = "bing" if p.color == MangqiKamPiece.ColorSide.RED else "zu"
		_:
			kind = "zu"
	var path := "%s%s-%s.png" % [PIECE_ART_DIR, side, kind]
	if kind == "bing" and not ResourceLoader.exists(path) and not FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		path = "%s%s-zu.png" % [PIECE_ART_DIR, side]
	return path

func _piece_tex(p: MangqiKamPiece) -> Texture2D:
	var path := PIECE_ART_DIR + "hidden.png" if not p.is_revealed else _face_path(p)
	return _load_tex(path)

func _board_rect() -> Rect2:
	var w := size.x
	var h := size.y
	var aw := maxf(1.0, w - _pad * 2.0)
	var ah := maxf(1.0, h - _pad * 2.0)
	var aspect := _tex_w / maxf(1.0, _tex_h)
	var bw := aw
	var bh := bw / aspect
	if bh > ah:
		bh = ah
		bw = bh * aspect
	var ox := (w - bw) * 0.5
	var oy := (h - bh) * 0.5
	return Rect2(ox, oy, bw, bh)

func _cell_center(x: int, y: int) -> Vector2:
	var r := _board_rect()
	var gx := float(_grid_x[clampi(x, 0, _grid_x.size() - 1)])
	var gy := float(_grid_y[clampi(y, 0, _grid_y.size() - 1)])
	return Vector2(
		r.position.x + (gx / _tex_w) * r.size.x,
		r.position.y + (gy / _tex_h) * r.size.y
	)

func _min_spacing() -> float:
	var r := _board_rect()
	var min_s := 1e12
	for i in range(1, _grid_x.size()):
		var d: float = absf(float(_grid_x[i]) - float(_grid_x[i - 1])) / _tex_w * r.size.x
		if d > 0.0 and d < min_s:
			min_s = d
	for i in range(1, _grid_y.size()):
		var d2: float = absf(float(_grid_y[i]) - float(_grid_y[i - 1])) / _tex_h * r.size.y
		if d2 > 0.0 and d2 < min_s:
			min_s = d2
	if min_s >= 1e12:
		return minf(r.size.x / 8.0, r.size.y / 9.0)
	return min_s

func _pos_to_cell(pos: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := 1e12
	for x in 9:
		for y in 10:
			var c := _cell_center(x, y)
			var d := c.distance_squared_to(pos)
			if d < best_d:
				best_d = d
				best = Vector2i(x, y)
	var hit_r := _min_spacing() * 0.45
	if best_d <= hit_r * hit_r:
		return best
	return Vector2i(-1, -1)

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var cell := _pos_to_cell(mb.position)
			if cell.x >= 0:
				cell_clicked.emit(cell.x, cell.y)

func _draw() -> void:
	var r := _board_rect()
	if _tex_board != null:
		draw_texture_rect(_tex_board, r, false)
	# Do not draw programmatic grid lines or 楚河／漢界 glyphs over the art.

	var sp := _min_spacing()
	var pr := sp * PIECE_RADIUS_FRAC

	# Highlights
	for h in _highlights:
		var c: Vector2 = _cell_center(h.x, h.y)
		draw_circle(c, sp * 0.22, Color(0.45, 0.75, 0.55, 0.45))

	# Selected
	if _selected.x >= 0:
		var sc := _cell_center(_selected.x, _selected.y)
		draw_arc(sc, pr * 1.08, 0, TAU, 48, MangqiArtTheme.SELECT_RIM, 3.0)

	# Pieces — classic round wood PNG discs (glyph baked in art)
	if board == null:
		return
	for x in 9:
		for y in 10:
			var p: MangqiKamPiece = board.get_piece(x, y)
			if p == null:
				continue
			var c2 := _cell_center(x, y)
			_draw_piece(c2, pr, p)

func _draw_piece(c: Vector2, pr: float, p: MangqiKamPiece) -> void:
	var tex := _piece_tex(p)
	var side := pr * 2.0
	var rect := Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side))
	if tex != null:
		draw_texture_rect(tex, rect, false)
	else:
		# Last-resort fallback only if PNG failed to import — never the normal path.
		draw_circle(c, pr, MangqiArtTheme.PIECE_FACE if p.is_revealed else MangqiArtTheme.DARK_FACE)
