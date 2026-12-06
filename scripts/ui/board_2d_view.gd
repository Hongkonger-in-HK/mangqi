## 2D match board — painted 4×8 ink grid + 隸書 round wood discs.
## Face-up pieces are PNG discs (no extra glyph). Face-down pieces are hidden.png only.
class_name MangqiBoard2DView
extends Control

signal cell_clicked(x: int, y: int)

## Board color presets (kept for API). Not applied as tints: they wash out the ink board.
const BOARD_WHITE := Color("#F5F5F7")
const BOARD_LIGHT_WOOD := Color("#E8E8EC")
const BOARD_CREAM := Color("#FAFAFC")

const PIECE_FONT_PATH := "res://assets/fonts/mangqi-piece-kai-subset.ttf"
const BOARD_TEX_PATH := "res://assets/board/board-4x8.png"
## Draft Jacky 2026-11-20 boards (transparent 2752×1536). Do not overwrite live board-4p-*.png until approved.
const FOUR_BOARD_HAN := "res://assets/board/_draft_4p_jacky_20261120/board-4p-hanjie-alpha-20261120.png"
const FOUR_BOARD_CHU := "res://assets/board/_draft_4p_jacky_20261120/board-4p-chuhe-alpha-20261120.png"
const PIECE_ART_DIR := "res://assets/pieces/lishu/"

## board-4x8.png is 1600×900. Ink-line centers (px) measured on that file.
## Remeasured 2026-11-10 after Gemini-board-flat-1-smooth-alpha → board-4x8
## (board nearly fills the canvas; previous 200.5/1400.5/149/749.5 no longer match).
const BOARD_ART_W := 1600.0
const BOARD_ART_H := 900.0
const GRID_LINE_LEFT := 68.14
const GRID_LINE_RIGHT := 1527.43
const GRID_LINE_TOP := 72.17
const GRID_LINE_BOTTOM := 825.84

## Draft 2752×1536 PNG (transparent margins). Ink-line centers averaged on 漢界/楚河 drafts.
const FOUR_ART_W := 2752.0
const FOUR_ART_H := 1536.0
const FOUR_ROW_Y: Array = [136.57, 452.5, 767.88, 1083.21, 1399.53]
const FOUR_LEFT_X: Array = [79.19, 359.2, 641.68, 924.45, 1207.45]
const FOUR_RIGHT_X: Array = [1549.2, 1832.9, 2114.43, 2396.91, 2676.68]
## Light vermillion wash over the half that is not to move. Outlines stay visible.
const FOUR_BLIND_SHADE := Color(0.75, 0.12, 0.10, 0.32)

## Disc button vs cell. PNG content is already circular; leave a gap so discs don't cover ink lines.
const DISC_SCALE := 0.90

## One grid slot: expands to fill; hosts a perfectly square circular disc button centered inside.
class DiscCell extends Control:
	var disc: Button
	var gx: int = 0
	var gy: int = 0
	signal cell_pressed(x: int, y: int)

	func _init(px: int = 0, py: int = 0) -> void:
		gx = px
		gy = py

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		clip_contents = false
		disc = Button.new()
		disc.focus_mode = Control.FOCUS_NONE
		disc.flat = true
		disc.clip_contents = false
		disc.mouse_filter = Control.MOUSE_FILTER_STOP
		disc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		disc.alignment = HORIZONTAL_ALIGNMENT_CENTER
		disc.text = ""
		disc.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		disc.pressed.connect(func() -> void: cell_pressed.emit(gx, gy))
		add_child(disc)
		_layout_disc()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			_layout_disc()

	func _layout_disc() -> void:
		if disc == null:
			return
		var side := minf(size.x, size.y) * DISC_SCALE
		if side < 4.0:
			return
		disc.custom_minimum_size = Vector2(side, side)
		disc.size = Vector2(side, side)
		disc.position = Vector2((size.x - side) * 0.5, (size.y - side) * 0.5)

var board_color: Color = BOARD_WHITE
var _aspect: AspectRatioContainer
var _frame: Panel
var _board_tex: TextureRect
var _grid: GridContainer
var _cells: Array = []  # [x][y] -> DiscCell
var _selected: Vector2i = Vector2i(-1, -1)
var _piece_font: Font = null
var _tex_cache: Dictionary = {}
## Four-mode river divider (classic keeps continuous 8-col grid).
var _river_enabled: bool = false
var _river_label: String = ""
var _river_panel: Panel = null
var _river_label_node: Label = null
var _board_root: Control = null  # holds grid or left|river|right
var _shade_left: ColorRect = null
var _shade_right: ColorRect = null
## Four-mode only. Updated as soon as the active half changes (not on a later redraw).
var _four_blind_enabled: bool = false
var _four_blind_left_active: bool = true

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_piece_font = _load_piece_font()
	_build()

func _load_piece_font() -> Font:
	# Kept loaded so older screenshot checks still see a font. Not drawn on discs.
	if ResourceLoader.exists(PIECE_FONT_PATH):
		var f: Resource = load(PIECE_FONT_PATH)
		if f is Font:
			return f as Font
	push_warning("MangqiBoard2DView: piece font missing at %s" % PIECE_FONT_PATH)
	return null

func _load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			_tex_cache[path] = res
			return res as Texture2D
	# Fallback: load PNG bytes directly (covers fresh artist drops before reimport)
	var img := Image.new()
	var err := img.load(ProjectSettings.globalize_path(path))
	if err == OK:
		var tex := ImageTexture.create_from_image(img)
		_tex_cache[path] = tex
		return tex
	push_warning("MangqiBoard2DView: missing art %s" % path)
	_tex_cache[path] = null
	return null

func set_board_color(c: Color) -> void:
	# Presets stay callable. The painted ink board is the approved default and is not tinted.
	board_color = c

func reset_camera() -> void:
	pass

func notify_viewport_size(_sz: Vector2) -> void:
	pass

func _make_outer_frame_style() -> StyleBoxFlat:
	# Soft drop shadow only. The PNG already has paper margin and the ink frame.
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0, 0, 0, 0)
	st.shadow_color = Color(0, 0, 0, 0.38)
	st.shadow_size = 16
	st.shadow_offset = Vector2(0, 5)
	return st

func _board_aspect_ratio() -> float:
	return BOARD_ART_W / BOARD_ART_H

func _build() -> void:
	_aspect = AspectRatioContainer.new()
	_aspect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_aspect.ratio = _board_aspect_ratio()
	_aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	_aspect.alignment_horizontal = AspectRatioContainer.ALIGNMENT_CENTER
	_aspect.alignment_vertical = AspectRatioContainer.ALIGNMENT_CENTER
	add_child(_aspect)

	_frame = Panel.new()
	_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_theme_stylebox_override("panel", _make_outer_frame_style())
	_aspect.add_child(_frame)

	_board_tex = TextureRect.new()
	_board_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_board_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_board_tex.texture = _load_tex(BOARD_TEX_PATH)
	_frame.add_child(_board_tex)

	_board_root = Control.new()
	_board_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_board_root)
	_rebuild_cells_layout()

## Enable/disable four-mode center river (楚河/漢界). Classic path leaves this off.
func set_river_divider(enabled: bool, label: String = "") -> void:
	if _river_enabled == enabled and _river_label == label and _board_root != null and not _cells.is_empty():
		if enabled and _river_label_node != null:
			_river_label_node.text = label
		return
	_river_enabled = enabled
	_river_label = label
	if _board_root == null:
		return
	_rebuild_cells_layout()


func _clear_board_root() -> void:
	if _board_root == null:
		return
	var kids: Array = _board_root.get_children()
	for c in kids:
		_board_root.remove_child(c)
		c.free()
	_grid = null
	_river_panel = null
	_river_label_node = null
	_shade_left = null
	_shade_right = null
	_cells.clear()


func _make_half_grid(cols: Array) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols.size()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 0)
	g.add_theme_constant_override("v_separation", 0)
	return g


func _place_cells_in_grid(g: GridContainer, cols: Array) -> void:
	for y in MangqiBoard.HEIGHT:
		for x in cols:
			var cell := DiscCell.new(x, y)
			cell.cell_pressed.connect(_on_btn)
			g.add_child(cell)
			_cells[x][y] = cell
			if cell.disc != null:
				_style_empty(cell.disc)
			else:
				# Disc created in _ready; style after enter tree via deferred.
				cell.ready.connect(func() -> void: _style_empty(cell.disc))


func _rebuild_cells_layout() -> void:
	if _board_root == null:
		return
	_clear_board_root()
	_cells.clear()
	for x in MangqiBoard.WIDTH:
		var col: Array = []
		col.resize(MangqiBoard.HEIGHT)
		_cells.append(col)

	if not _river_enabled:
		if _aspect != null:
			_aspect.ratio = _board_aspect_ratio()
		if _board_tex != null:
			_board_tex.texture = _load_tex(BOARD_TEX_PATH)
		_grid = GridContainer.new()
		_grid.columns = MangqiBoard.WIDTH
		_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid.anchor_left = GRID_LINE_LEFT / BOARD_ART_W
		_grid.anchor_top = GRID_LINE_TOP / BOARD_ART_H
		_grid.anchor_right = GRID_LINE_RIGHT / BOARD_ART_W
		_grid.anchor_bottom = GRID_LINE_BOTTOM / BOARD_ART_H
		_grid.offset_left = 0
		_grid.offset_top = 0
		_grid.offset_right = 0
		_grid.offset_bottom = 0
		_grid.add_theme_constant_override("h_separation", 0)
		_grid.add_theme_constant_override("v_separation", 0)
		_board_root.add_child(_grid)
		for y in MangqiBoard.HEIGHT:
			for x in MangqiBoard.WIDTH:
				var cell := DiscCell.new(x, y)
				cell.cell_pressed.connect(_on_btn)
				_grid.add_child(cell)
				_cells[x][y] = cell
				if cell.disc != null:
					_style_empty(cell.disc)
		return

	# Four-mode: painted board already has 漢界/楚河. Pieces sit on the measured squares.
	if _aspect != null:
		_aspect.ratio = FOUR_ART_W / FOUR_ART_H
	if _board_tex != null:
		var art_path := FOUR_BOARD_HAN if _river_label == "漢界" else FOUR_BOARD_CHU
		var four_tex := _load_tex(art_path)
		if four_tex == null:
			push_error("MangqiBoard2DView: four board art missing %s (not falling back to classic board-4x8)" % art_path)
		_board_tex.texture = four_tex
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var cell := DiscCell.new(x, y)
			cell.cell_pressed.connect(_on_btn)
			var xs: Array = FOUR_LEFT_X if x < 4 else FOUR_RIGHT_X
			var i := x if x < 4 else x - 4
			cell.anchor_left = float(xs[i]) / FOUR_ART_W
			cell.anchor_right = float(xs[i + 1]) / FOUR_ART_W
			cell.anchor_top = float(FOUR_ROW_Y[y]) / FOUR_ART_H
			cell.anchor_bottom = float(FOUR_ROW_Y[y + 1]) / FOUR_ART_H
			cell.offset_left = 0
			cell.offset_top = 0
			cell.offset_right = 0
			cell.offset_bottom = 0
			cell.mouse_filter = Control.MOUSE_FILTER_STOP
			_board_root.add_child(cell)
			_cells[x][y] = cell
			if cell.disc != null:
				_style_empty(cell.disc)
	# Same parent and anchor space as DiscCell. Drawn after pieces.
	_shade_left = _make_half_shade(FOUR_LEFT_X)
	_shade_right = _make_half_shade(FOUR_RIGHT_X)
	_board_root.add_child(_shade_left)
	_board_root.add_child(_shade_right)
	_apply_blind_shades()


func _make_half_shade(xs: Array) -> ColorRect:
	var rect := ColorRect.new()
	rect.name = "BlindShade"
	rect.color = FOUR_BLIND_SHADE
	rect.visible = false
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.z_index = 5
	rect.anchor_left = float(xs[0]) / FOUR_ART_W
	rect.anchor_right = float(xs[xs.size() - 1]) / FOUR_ART_W
	rect.anchor_top = float(FOUR_ROW_Y[0]) / FOUR_ART_H
	rect.anchor_bottom = float(FOUR_ROW_Y[FOUR_ROW_Y.size() - 1]) / FOUR_ART_H
	rect.offset_left = 0.0
	rect.offset_top = 0.0
	rect.offset_right = 0.0
	rect.offset_bottom = 0.0
	return rect


## left_half_active: true while the left 16 are to move (shade the right 16).
## Takes effect immediately. Classic layout has no shade nodes, so this is a no-op there.
func set_four_blind_shade(left_half_active: bool) -> void:
	_four_blind_enabled = true
	_four_blind_left_active = left_half_active
	_apply_blind_shades()


func clear_four_blind_shade() -> void:
	_four_blind_enabled = false
	_apply_blind_shades()


func _apply_blind_shades() -> void:
	if _shade_left == null or _shade_right == null or not _river_enabled:
		return
	var show_left := _four_blind_enabled and not _four_blind_left_active
	var show_right := _four_blind_enabled and _four_blind_left_active
	_push_shade(_shade_left, show_left)
	_push_shade(_shade_right, show_right)


func _push_shade(rect: ColorRect, on: bool) -> void:
	# Visual hint only. Cross-river destinations sit on the inactive half;
	# the shade must never swallow those clicks (rules reject the wrong half).
	rect.color = FOUR_BLIND_SHADE
	rect.visible = on
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if on:
		rect.move_to_front()


func _on_btn(x: int, y: int) -> void:
	cell_clicked.emit(x, y)

func sync_from_board(board: MangqiBoard, selected: Vector2i = Vector2i(-1, -1), peek: Vector2i = Vector2i(-1, -1)) -> void:
	_selected = selected
	if _cells.is_empty():
		return
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			if x >= _cells.size() or _cells[x] == null:
				continue
			var cell: DiscCell = _cells[x][y]
			if cell == null or cell.disc == null:
				continue
			cell._layout_disc()
			var p: MangqiPiece = board.get_piece(x, y)
			var is_sel := selected.x == x and selected.y == y
			var is_peek := peek.x == x and peek.y == y
			if p == null:
				_style_empty(cell.disc)
			else:
				_style_piece(cell.disc, p, is_sel, is_peek and not p.is_revealed)

func _enforce_square_cells() -> void:
	if _cells.is_empty():
		return
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var cell: DiscCell = _cells[x][y]
			if cell != null:
				cell._layout_disc()

func _ensure_art(btn: Button) -> TextureRect:
	var art := btn.get_node_or_null("PieceArt") as TextureRect
	if art == null:
		art = TextureRect.new()
		art.name = "PieceArt"
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		btn.add_child(art)
	return art

func _ensure_ring(btn: Button) -> Panel:
	var ring := btn.get_node_or_null("SelectRing") as Panel
	if ring == null:
		ring = Panel.new()
		ring.name = "SelectRing"
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ring.visible = false
		btn.add_child(ring)
	return ring

func _clear_btn_chrome(btn: Button) -> void:
	var empty := StyleBoxEmpty.new()
	btn.flat = true
	btn.clip_contents = false
	btn.text = ""
	btn.icon = null
	btn.expand_icon = false
	btn.add_theme_stylebox_override("normal", empty)
	btn.add_theme_stylebox_override("hover", empty)
	btn.add_theme_stylebox_override("pressed", empty)
	btn.add_theme_stylebox_override("disabled", empty)
	btn.add_theme_stylebox_override("focus", empty)

func _ring_style(col: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0, 0, 0, 0)
	st.draw_center = false
	st.corner_radius_top_left = 999
	st.corner_radius_top_right = 999
	st.corner_radius_bottom_left = 999
	st.corner_radius_bottom_right = 999
	st.border_width_left = 3
	st.border_width_right = 3
	st.border_width_top = 3
	st.border_width_bottom = 3
	st.border_color = col
	st.anti_aliasing = true
	return st

func _style_empty(btn: Button) -> void:
	if btn == null:
		return
	_clear_btn_chrome(btn)
	var art := _ensure_art(btn)
	art.texture = null
	art.visible = false
	var ring := _ensure_ring(btn)
	ring.visible = false

func _face_path(p: MangqiPiece) -> String:
	var side := "red" if p.color == MangqiPiece.ColorSide.RED else "black"
	var kind := ""
	match p.type:
		MangqiPiece.Type.GENERAL:
			# Red king is painted 帥 (red-shi.png). Black king is 將 (black-jiang.png).
			kind = "shi" if p.color == MangqiPiece.ColorSide.RED else "jiang"
		MangqiPiece.Type.ADVISOR:
			# Red advisor is 仕, distinct file from the red king.
			kind = "shi-advisor" if p.color == MangqiPiece.ColorSide.RED else "shi"
		MangqiPiece.Type.CHARIOT:
			kind = "ju"
		MangqiPiece.Type.HORSE:
			kind = "ma"
		MangqiPiece.Type.CANNON:
			kind = "pao"
		MangqiPiece.Type.ELEPHANT:
			kind = "xiang"
		MangqiPiece.Type.SOLDIER:
			# Red soldier display art: bing (fallback zu if missing).
			kind = "bing" if p.color == MangqiPiece.ColorSide.RED else "zu"
		_:
			kind = "zu"
	var path := "%s%s-%s.png" % [PIECE_ART_DIR, side, kind]
	# Fallback only if bing file truly absent (PNG may exist before Godot reimport)
	if kind == "bing" and not ResourceLoader.exists(path) and not FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		path = "%s%s-zu.png" % [PIECE_ART_DIR, side]
	return path

func _style_piece(btn: Button, p: MangqiPiece, selected: bool, peeked: bool = false) -> void:
	_clear_btn_chrome(btn)
	var art := _ensure_art(btn)
	var path := PIECE_ART_DIR + "hidden.png" if not p.is_revealed else _face_path(p)
	var tex := _load_tex(path)
	art.texture = tex
	art.visible = tex != null
	if tex == null and p.is_revealed:
		# Last-resort fallback only if the PNG failed to import. Normal path draws no text.
		btn.text = p.display_name()
		if _piece_font != null:
			btn.add_theme_font_override("font", _piece_font)
	var ring := _ensure_ring(btn)
	if selected or peeked:
		var col := MangqiArtTheme.ACCENT if peeked else MangqiArtTheme.SELECT_RIM
		ring.add_theme_stylebox_override("panel", _ring_style(col))
		ring.visible = true
	else:
		ring.visible = false
