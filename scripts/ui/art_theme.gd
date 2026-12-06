## Art style C — 現代極簡 (Modern Minimal). Tokens + StyleBox helpers.
## Source mockup: Docs/art_drafts/C_modern_minimal.png
class_name MangqiArtTheme
extends RefCounted

const STYLE_ID := "C"
const STYLE_NAME := "現代極簡"
const STYLE_NAME_EN := "Modern Minimal"

# --- Environment / HUD ---
const BG_DEEP := Color("#121214")
const BG_PANEL := Color("#1C1C20")
const BG_PANEL_ELEV := Color("#292930")
const BG_FOOTER := Color("#1A1A1E")
const TEXT_PRIMARY := Color("#E8E8EC")
const TEXT_MUTED := Color("#8A8A92")
const ACCENT := Color("#78C8B4")  # teal
const ACCENT_DIM := Color("#4A8A7C")
const WARN := Color("#E86E74")
const OK := Color("#6BCB8E")

# --- Board ---
const BOARD_SURFACE := Color("#F5F5F7")
const BOARD_LINE := Color("#B4B4BC")
const BOARD_OUTER := Color("#D0D0D6")
const FELT := BG_DEEP
const EMPTY_CELL := Color(0.92, 0.92, 0.94, 0.18)

# --- Pieces (circular flat discs) ---
const PIECE_FACE := Color("#FFFFFF")
const PIECE_FACE_SELECTED := Color("#E8FFF8")
const RED_GLYPH := Color("#E85F69")
const RED_RIM := Color("#E85F69")
const BLACK_GLYPH := Color("#2A2A30")
const BLACK_RIM := Color("#3A3A42")
const DARK_FACE := Color("#3A3A42")
const DARK_FACE_MID := Color("#46464E")
const DARK_RIM := Color("#2A2A30")
const DARK_DOT := Color("#2A2A30")
const SELECT_RIM := Color("#78C8B4")

const PIECE_FONT_SIZE := 48
const UI_FONT_PATH := "res://assets/fonts/mangqi-ui-kai-subset.ttf"

const CELL_SEP := 6
const FRAME_BORDER := 4
const SURFACE_PAD := 12
const BOARD_CORNER := 14

static var _ui_font: Font = null


static func ui_font() -> Font:
	if _ui_font != null:
		return _ui_font
	if ResourceLoader.exists(UI_FONT_PATH):
		_ui_font = load(UI_FONT_PATH) as Font
	return _ui_font


static func ensure_ui_font() -> void:
	## Set ThemeDB fallback so Label/Button/OptionButton show CJK on Web (no system fonts).
	var f: Font = ui_font()
	if f == null:
		push_warning("MangqiArtTheme: UI font missing at %s" % UI_FONT_PATH)
		return
	ThemeDB.fallback_font = f
	if ThemeDB.fallback_font_size < 14:
		ThemeDB.fallback_font_size = 16


static func apply_ui_font(ctrl: Control) -> void:
	var f: Font = ui_font()
	if f == null or ctrl == null:
		return
	if ctrl is Label or ctrl is Button or ctrl is LineEdit or ctrl is OptionButton or ctrl is RichTextLabel or ctrl is TextEdit or ctrl is CheckBox or ctrl is CheckButton:
		ctrl.add_theme_font_override("font", f)
	if ctrl is RichTextLabel:
		ctrl.add_theme_font_override("normal_font", f)
		ctrl.add_theme_font_override("bold_font", f)


static func panel_style(elev: bool = false) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = BG_PANEL_ELEV if elev else BG_PANEL
	st.corner_radius_top_left = 12
	st.corner_radius_top_right = 12
	st.corner_radius_bottom_left = 12
	st.corner_radius_bottom_right = 12
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 16
	st.content_margin_bottom = 16
	st.border_width_left = 1
	st.border_width_right = 1
	st.border_width_top = 1
	st.border_width_bottom = 1
	st.border_color = Color(1, 1, 1, 0.06)
	return st


static func outline_button_style(pressed: bool = false, primary: bool = false) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	if primary:
		st.bg_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.18 if not pressed else 0.32)
		st.border_color = ACCENT
	else:
		st.bg_color = Color(1, 1, 1, 0.04 if not pressed else 0.10)
		st.border_color = Color(1, 1, 1, 0.22)
	st.corner_radius_top_left = 8
	st.corner_radius_top_right = 8
	st.corner_radius_bottom_left = 8
	st.corner_radius_bottom_right = 8
	st.border_width_left = 1
	st.border_width_right = 1
	st.border_width_top = 1
	st.border_width_bottom = 1
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	return st


static func apply_outline_button(btn: Button, primary: bool = false) -> void:
	var normal: StyleBoxFlat = outline_button_style(false, primary)
	var hover: StyleBoxFlat = outline_button_style(false, primary)
	hover.bg_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.22) if primary else Color(1, 1, 1, 0.08)
	var press: StyleBoxFlat = outline_button_style(true, primary)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", press)
	btn.add_theme_stylebox_override("focus", normal)
	btn.add_theme_stylebox_override("disabled", normal)
	var fc: Color = ACCENT if primary else TEXT_PRIMARY
	btn.add_theme_color_override("font_color", fc)
	btn.add_theme_color_override("font_hover_color", ACCENT)
	btn.add_theme_color_override("font_pressed_color", ACCENT)
	btn.add_theme_color_override("font_disabled_color", TEXT_MUTED)
	var uf: Font = ui_font()
	if uf != null:
		btn.add_theme_font_override("font", uf)


static func make_dark_disc_texture(size: int = 128) -> ImageTexture:
	## Vinyl-like blank dark disc: concentric rings + center dot.
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx: float = float(size) * 0.5
	var cy: float = float(size) * 0.5
	var r_max: float = float(size) * 0.48
	for y in size:
		for x in size:
			var dx := float(x) + 0.5 - cx
			var dy := float(y) + 0.5 - cy
			var d: float = sqrt(dx * dx + dy * dy)
			if d > r_max:
				continue
			var tt: float = d / r_max
			# Base charcoal with subtle ring modulation
			var ring: float = absf(sin(tt * PI * 5.5))
			var shade: float = 0.22 + 0.06 * ring + 0.04 * (1.0 - tt)
			if d < r_max * 0.06:
				shade = 0.14  # center dot
			elif d > r_max * 0.92:
				shade = 0.16  # rim darken
			img.set_pixel(x, y, Color(shade, shade, shade + 0.02, 1.0))
	return ImageTexture.create_from_image(img)
