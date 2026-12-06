## Classic-only captured tray: 5×3 visible slots, data capacity 16.
## Does not alter MangqiCapturedTray (2×8 roster + red cross, used by four).
## 16th piece: data is kept, not painted (Jacky 2026-11-10 12:39 — 吃光即終局, no extra HUD).
class_name MangqiClassicCapturedTray
extends Control

const PIECE_ART_DIR := "res://assets/pieces/lishu/"
const COLS := 3
const ROWS := 5
const VISUAL_SLOTS := 15
const DATA_CAPACITY := 16

var _tex_cache: Dictionary = {}
## Up to DATA_CAPACITY entries: {color, type}
var _data: Array = []
var _slots: Array = []  # visual 15: {wrap, art, empty}
var _panel: PanelContainer
var _grid_host: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	custom_minimum_size = Vector2(132, 132)
	_build()
	_layout_slots()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_slots()

func set_captured_pieces(pieces: Array) -> void:
	_data.clear()
	for p in pieces:
		if _data.size() >= DATA_CAPACITY:
			break
		if p is Dictionary:
			_data.append({"color": int(p.get("color", 0)), "type": int(p.get("type", 0))})
	_paint()

func data_count() -> int:
	return _data.size()

func painted_count() -> int:
	return mini(_data.size(), VISUAL_SLOTS)

func grid_columns() -> int:
	return COLS

func grid_rows() -> int:
	return ROWS

func visual_slot_count() -> int:
	return _slots.size()

func has_overflow_badge() -> bool:
	## Explicitly no +1 / stack badge.
	return false

func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_slots.clear()
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_theme_stylebox_override("panel", MangqiClassicHudChrome.tray_panel_style())
	add_child(_panel)
	_grid_host = Control.new()
	_grid_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel.add_child(_grid_host)
	# PanelContainer 排完才有正確 host 尺寸；跟 resized 再排一次，避免只吃到外層舊值。
	_grid_host.resized.connect(_layout_slots)
	var empty_tex: Texture2D = MangqiClassicHudChrome.empty_slot_texture()
	for i in VISUAL_SLOTS:
		var wrap := Control.new()
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid_host.add_child(wrap)
		var empty := TextureRect.new()
		empty.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		empty.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		empty.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty.texture = empty_tex
		wrap.add_child(empty)
		var art := TextureRect.new()
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.visible = false
		wrap.add_child(art)
		_slots.append({
			"wrap": wrap,
			"art": art,
			"empty": empty,
			"row": int(i / COLS),
			"col": int(i % COLS),
		})

func _style_margins() -> Vector4:
	## StyleBox 內容邊距（左、上、右、下）。PanelContainer 用同一組值縮 _grid_host。
	var m := Vector4(8.0, 8.0, 8.0, 8.0)
	if _panel != null:
		var st: StyleBox = _panel.get_theme_stylebox("panel")
		if st != null:
			m = Vector4(
				st.get_margin(SIDE_LEFT),
				st.get_margin(SIDE_TOP),
				st.get_margin(SIDE_RIGHT),
				st.get_margin(SIDE_BOTTOM)
			)
	return m


func _host_inner_size() -> Vector2:
	## 格子座標相對 _grid_host，必須用 host 實際尺寸。尚未排版時才以外層扣 StyleBox 邊距推估。
	var m := _style_margins()
	var outer := size
	if outer.x < 8.0:
		outer.x = custom_minimum_size.x
	if outer.y < 8.0:
		outer.y = custom_minimum_size.y
	var estimated := Vector2(maxf(8.0, outer.x - m.x - m.z), maxf(8.0, outer.y - m.y - m.w))
	if _grid_host != null and _grid_host.size.x >= 8.0 and _grid_host.size.y >= 8.0:
		return _grid_host.size
	return estimated


func grid_margins_in_card() -> Dictionary:
	## 卡片外緣到 5×3 格子包圍盒的邊距（像素）。供程式量測左右／上下是否相等。
	var out := {
		"left": 0.0,
		"right": 0.0,
		"top": 0.0,
		"bottom": 0.0,
		"card": Rect2(),
		"grid": Rect2(),
		"host": Vector2(),
	}
	if _slots.is_empty():
		return out
	var card := get_global_rect()
	var grid := Rect2()
	var started := false
	for s in _slots:
		var wrap: Control = s["wrap"]
		var r := wrap.get_global_rect()
		if not started:
			grid = r
			started = true
		else:
			grid = grid.merge(r)
	out["card"] = card
	out["grid"] = grid
	out["host"] = _grid_host.size if _grid_host else Vector2()
	out["left"] = grid.position.x - card.position.x
	out["right"] = card.position.x + card.size.x - (grid.position.x + grid.size.x)
	out["top"] = grid.position.y - card.position.y
	out["bottom"] = card.position.y + card.size.y - (grid.position.y + grid.size.y)
	return out


func _layout_slots() -> void:
	if _slots.is_empty() or _grid_host == null:
		return
	# 高度仍跟 5×3 格子走，淺色卡片不要在格子下方留空木紋。
	# 格子是 _grid_host 的子節點，host 已在 PanelContainer 內被 StyleBox content_margin 縮過。
	# 不可再以外層 Control.size 加 pad：左邊／上邊會被「容器邊距 + pad」雙計，右邊／下邊幾乎貼齊。
	var m := _style_margins()
	var host := _host_inner_size()
	var gap := 4.0
	var avail_w: float = maxf(8.0, host.x)
	var slot: float = (avail_w - gap * float(COLS - 1)) / float(COLS)
	slot = clampf(slot, 28.0, 84.0)
	var grid_w: float = float(COLS) * slot + float(COLS - 1) * gap
	var grid_h: float = float(ROWS) * slot + float(ROWS - 1) * gap
	# 外層最小尺寸 = 格子 + StyleBox 四邊（不再另外加一份 pad），卡片外緣與棋盤間距維持原樣。
	var want := Vector2(maxf(132.0, grid_w + m.x + m.z), grid_h + m.y + m.w)
	if absf(custom_minimum_size.x - want.x) > 0.5 or absf(custom_minimum_size.y - want.y) > 0.5:
		custom_minimum_size = want
	# 在 host 內水平、垂直置中。奇數剩餘像素用 floor，左右／上下最多差 1px。
	var ox: float = floorf((host.x - grid_w) * 0.5)
	var oy: float = floorf((host.y - grid_h) * 0.5)
	for s in _slots:
		var wrap: Control = s["wrap"]
		var row: int = int(s["row"])
		var col: int = int(s["col"])
		var x: float = ox + float(col) * (slot + gap)
		var y: float = oy + float(row) * (slot + gap)
		wrap.position = Vector2(x, y)
		wrap.size = Vector2(slot, slot)
		s["layout_x"] = x
		s["layout_y"] = y
		s["slot"] = slot

func _paint() -> void:
	for i in _slots.size():
		var s: Dictionary = _slots[i]
		var art: TextureRect = s["art"]
		var empty: TextureRect = s["empty"]
		if i < _data.size():
			var piece: Dictionary = _data[i]
			art.texture = _load_tex(_face_path(int(piece["color"]), int(piece["type"])))
			art.visible = art.texture != null
			empty.visible = not art.visible
		else:
			art.texture = null
			art.visible = false
			empty.visible = true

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
