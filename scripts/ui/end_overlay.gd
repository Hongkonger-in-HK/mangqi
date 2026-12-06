## Fullscreen end-game overlay: style-A victory/defeat art, or title-only for draws.
class_name MangqiEndOverlay
extends Control

enum Kind { WIN, LOSS, PVP_WIN, DRAW }

const VICTORY_TEX := "res://assets/ui/end_overlay/Gemini-winlose-A-victory.png"
const DEFEAT_TEX := "res://assets/ui/end_overlay/Gemini-winlose-A-defeat.png"
const REMATCH_TEX := "res://assets/ui/end_overlay/Gemini-endbtn-A-rematch.png"
const CLOSE_TEX := "res://assets/ui/end_overlay/Gemini-endbtn-A-close.png"
# Official A candy art is 1600×761 with a ~2.25:1 subject. Size the control so
# the visible capsule is about 68px tall and keep the source aspect (do not
# squash back to the old 140×44 outline buttons).
const BTN_SRC_W := 1600.0
const BTN_SRC_H := 761.0
const BTN_SUBJECT_H := 675.0
const BTN_TARGET_SUBJECT_H := 68.0

var _title: Label
var _graphic: TextureRect
var _sub: Label
var _close_btn: Button
var _rematch_btn: Button
var _btn_row: HBoxContainer
var _kind: Kind = Kind.WIN

signal closed
signal rematch_requested

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.1, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Style-A art fills the end layer; transparent pixels show the dimmed board.
	_graphic = TextureRect.new()
	_graphic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_graphic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_graphic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_graphic)
	_graphic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Info + buttons sit in the bottom ~20% transparent zone of the A art.
	var bottom := VBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 12)
	add_child(bottom)
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 0.80
	bottom.anchor_bottom = 1.0
	bottom.offset_left = 40
	bottom.offset_right = -40
	bottom.offset_top = 0
	bottom.offset_bottom = -32
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 32)
	_title.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	bottom.add_child(_title)

	_sub = Label.new()
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.add_theme_font_size_override("font_size", 18)
	_sub.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	bottom.add_child(_sub)

	_btn_row = HBoxContainer.new()
	_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_btn_row.add_theme_constant_override("separation", 20)
	_btn_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.add_child(_btn_row)

	# Optional; default hidden so four / stack / kam keep a close-only overlay.
	# Labels stay on the Button for existing smoke assertions, but typography
	# is already in the RGBA art, so the text is made invisible (no double glyphs).
	_rematch_btn = Button.new()
	_rematch_btn.visible = false
	_rematch_btn.pressed.connect(func() -> void:
		visible = false
		rematch_requested.emit()
	)
	_btn_row.add_child(_rematch_btn)
	_apply_candy_button(_rematch_btn, REMATCH_TEX, "新對局")

	_close_btn = Button.new()
	_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_close_btn.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	_btn_row.add_child(_close_btn)
	_apply_candy_button(_close_btn, CLOSE_TEX, "關閉")

func _candy_btn_size() -> Vector2:
	var h := BTN_TARGET_SUBJECT_H * BTN_SRC_H / BTN_SUBJECT_H
	var w := h * BTN_SRC_W / BTN_SRC_H
	return Vector2(roundf(w), roundf(h))


func _apply_candy_button(btn: Button, tex_path: String, label: String) -> void:
	btn.text = label
	btn.custom_minimum_size = _candy_btn_size()
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.clip_text = true
	var tex := load(tex_path) as Texture2D
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 0
	sb.texture_margin_top = 0
	sb.texture_margin_right = 0
	sb.texture_margin_bottom = 0
	sb.content_margin_left = 0
	sb.content_margin_top = 0
	sb.content_margin_right = 0
	sb.content_margin_bottom = 0
	for kind in ["normal", "hover", "pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(kind, sb)
	var invis := Color(0, 0, 0, 0)
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color", "font_outline_color"]:
		btn.add_theme_color_override(cn, invis)
	btn.add_theme_font_size_override("font_size", 1)
	btn.add_theme_constant_override("outline_size", 0)


func show_result(kind: Kind, title_text: String, subtitle: String = "", allow_rematch: bool = false) -> void:
	_kind = kind
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.text = title_text
	_title.visible = not _is_redundant_banner(title_text)
	_sub.text = subtitle
	_sub.visible = subtitle.strip_edges() != ""
	if _rematch_btn:
		_rematch_btn.visible = allow_rematch
	if kind == Kind.LOSS:
		_title.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	elif kind == Kind.DRAW:
		_title.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	else:
		_title.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
	var art := _art_for(kind)
	_graphic.texture = art
	_graphic.visible = art != null
	visible = true
	z_index = 100
	move_to_front()

func _is_redundant_banner(title_text: String) -> bool:
	var t := title_text.strip_edges()
	return t == "" or t == "你贏了" or t == "你贏了！" or t == "你輸了" or t == "你輸了！"

func _art_for(kind: Kind) -> Texture2D:
	# DRAW must never show the victory art, nor the old procedural trophy.
	if kind == Kind.DRAW:
		return null
	var path := DEFEAT_TEX if kind == Kind.LOSS else VICTORY_TEX
	return load(path) as Texture2D

static func _make_festive_image() -> Image:
	var w := 320
	var h := 200
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Warm glow backdrop
	for y in h:
		for x in w:
			var nx := (float(x) / w) * 2.0 - 1.0
			var ny := (float(y) / h) * 2.0 - 1.0
			var d := sqrt(nx * nx + ny * ny)
			if d < 0.95:
				var t := 1.0 - d
				var c := Color(1.0, 0.75 + 0.2 * t, 0.25, 0.15 + 0.55 * t * t)
				img.set_pixel(x, y, c)
	# Confetti dots
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261002
	var colors: Array = [
		Color("#E74C3C"), Color("#F1C40F"), Color("#2ECC71"),
		Color("#3498DB"), Color("#E67E22"), Color("#FFFFFF"),
	]
	for i in 80:
		var cx := rng.randi_range(10, w - 10)
		var cy := rng.randi_range(10, h - 10)
		var col: Color = colors[rng.randi_range(0, colors.size() - 1)]
		var r := rng.randi_range(2, 5)
		_fill_circle(img, cx, cy, r, col)
	# Trophy-ish triangle / star burst
	_fill_circle(img, w / 2, h / 2 + 10, 28, MangqiArtTheme.ACCENT)
	_fill_circle(img, w / 2, h / 2 + 10, 18, MangqiArtTheme.ACCENT)
	_fill_circle(img, w / 2, h / 2 - 8, 10, Color("#C8F0E4"))
	return img

static func _make_sad_image() -> Image:
	var w := 320
	var h := 200
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		for x in w:
			var nx := (float(x) / w) * 2.0 - 1.0
			var ny := (float(y) / h) * 2.0 - 1.0
			var d := sqrt(nx * nx * 0.8 + ny * ny)
			if d < 0.9:
				var t := 1.0 - d
				img.set_pixel(x, y, Color(0.25, 0.28, 0.38, 0.2 + 0.45 * t))
	# Rain drops
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 40:
		var cx := rng.randi_range(8, w - 8)
		var cy := rng.randi_range(8, h - 8)
		_fill_circle(img, cx, cy, 2, Color(0.55, 0.65, 0.85, 0.7))
		_fill_rect(img, cx - 1, cy - 8, 2, 8, Color(0.55, 0.65, 0.85, 0.45))
	# Sad face
	_fill_circle(img, w / 2, h / 2, 36, Color("#5A6478"))
	_fill_circle(img, w / 2 - 12, h / 2 - 8, 4, MangqiArtTheme.BG_DEEP)
	_fill_circle(img, w / 2 + 12, h / 2 - 8, 4, MangqiArtTheme.BG_DEEP)
	# Frown arc (approx)
	for a in range(200, 340, 4):
		var rad := deg_to_rad(float(a))
		var px := int(w / 2 + cos(rad) * 16)
		var py := int(h / 2 + 18 + sin(rad) * 10)
		_fill_circle(img, px, py, 2, MangqiArtTheme.BG_DEEP)
	return img

static func _fill_circle(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r * r:
				var x := cx + dx
				var y := cy + dy
				if x >= 0 and y >= 0 and x < w and y < h:
					var prev := img.get_pixel(x, y)
					if prev.a < 0.01:
						img.set_pixel(x, y, col)
					else:
						var a := col.a
						var out := Color(
							prev.r * (1.0 - a) + col.r * a,
							prev.g * (1.0 - a) + col.g * a,
							prev.b * (1.0 - a) + col.b * a,
							minf(1.0, prev.a + a)
						)
						img.set_pixel(x, y, out)

static func _fill_rect(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for y in range(y0, y0 + rh):
		for x in range(x0, x0 + rw):
			if x >= 0 and y >= 0 and x < w and y < h:
				img.set_pixel(x, y, col)
