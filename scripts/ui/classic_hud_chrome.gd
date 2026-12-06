## Classic-match HUD tokens and helpers (Gemini 4). Does not change Style C / MangqiArtTheme.
class_name MangqiClassicHudChrome
extends RefCounted

const CFG_PATH := "user://mangqi_ui.cfg"
const AUDIO_SECTION := "audio"
const AUDIO_MUSIC_KEY := "music"
const AUDIO_SFX_KEY := "sfx"
const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"

## Visual tokens aligned to Gemini-hud-layout-4 (not Style C #121214).
const BG_WARM := Color("#F3C07A")
const BG_WARM_LIGHT := Color("#F7D29A")
const TEXT_DARK := Color("#5C2E10")
const TEXT_NAME := Color("#5C2E10")
const TEXT_ON_COLOR := Color("#FFF8EE")
const TEXT_DISABLED := Color("#8A6A4A")
const TEXT_CLOCK := Color("#E89820")
const TEXT_FILL_WHITE := Color("#FFFDF8")
const TEXT_OUTLINE := Color("#5A2E12")
const ACTION_RIM := Color("#E8B02A")
const ACTION_TEXT := Color("#FFE566")
## Programmatic 行動鍵 fills after 分色. Do not overwrite Gemini-hud-btn-action.png.
const ACTION_FILL_RED := Color("#C41E2A")
const ACTION_FILL_BLACK := Color("#222226")
const ACTION_RIM_RED := Color("#8A141C")
const ACTION_RIM_BLACK := Color("#5A5A62")
const BTN_BROWN_LINE := Color("#5A2E12")

const BTN_RESIGN := Color("#E85A48")
const BTN_DRAW := Color("#F6C230")
const BTN_OPTIONS := Color("#4FBF4A")
const BTN_ACTION := Color("#2EB8F0")
const BTN_SKILL_LEFT := Color("#F5A422")
const BTN_SKILL_RIGHT := Color("#C45AD8")
const BTN_SKILL_BORDER := Color("#C48A3A")

## Layout tokens measured from Gemini-hud-layout-4 at 2752×1536, scaled to 1600×900.
const REF_SIZE := Vector2(1600, 900)
const SZ_TOP_BTN := Vector2(190, 96)
const SZ_TOP_BTN_FONT := 46
const SZ_TOP_BTN_OUTLINE := 7
const SZ_TOP_SEP := 24
const SZ_CLOCK_FONT := 64
const SZ_CLOCK_OUTLINE := 10
const SZ_AVATAR := 221
const SZ_AVATAR_INSET := 22
# v5: smaller than the avatar so the badge sits in the notch above the
# board corner instead of pressing onto the wood. 120px at 1600×900 keeps a
# proper candy badge (still taller than the 96px mid-top pills; ~54% of the
# 221px avatar). The control sits just above the visible wood (board art
# starts ~7px below the board control's top). Do not treat this as "almost
# avatar height" (that was the v4 210 token).
const SZ_ACTION := 120
const SZ_ACTION_FONT := 42
const SZ_ACTION_OUTLINE := 8
const SZ_ACTION_GAP := 10
const SZ_NAME_FONT := 58
const SZ_NAME_OUTLINE := 10
# v6: common seat size, matching the draft orange 「窺車」pill+rim at 1600×900.
# Gemini-hud-layout-4.png is 2752×1536 (sx=1600/2752, sy=900/1536).
# Tight pill+rim (gold-brown outline, excluding tray well/cream):
#   orange x 758–1418, y 1348–1508 → 661×161 draft → 384.3×94.3 px, aspect 4.11.
#   purple is the same height and narrower (label is shorter); rim-to-rim gap
#   33 draft px → 19.2 px; pair is canvas-centered. Tray inner pad ~24 draft
#   (~14 px) on each side; tray bottom lip is almost flush with the canvas.
# A looser prior bbox 745–1418 × 1333–1510 included a few tray-cream pixels
# and came out ~392×104, aspect ~3.8. v6 art is 3.46 (orange) / 3.40 (purple),
# flatter than v5's 320×138 (~2.32) but less flat than the tight 4.11 draft
# pill. Hitting 384×94 would stretch the art by ~19%. Prefer the brief's
# 392×104 on-screen visible size (stretch ~8.8%, within the allowed ~8–9%)
# so 「回棋（每局 1）」still fits at font 46 and the shells are not squashed
# back into the tall v5 box. The PNGs have a 10px transparent pad, so the
# button rect is slightly larger than the visible opaque rim:
#   visible ~392×104 → SZ_SKILL 395×107 (orange pad 10/2392 × 395 ≈ 1.7 px).
const SZ_SKILL := Vector2(395, 107)
# Same grade as mid-top 認輸／求和／選項 lettering (live text, not baked).
const SZ_SKILL_FONT := 46
const SZ_SKILL_OUTLINE := 7
# Layout gap between the two button rects. After ~1.7 px art pad on each
# facing edge, the visible rim-to-rim gap is ~19 px (draft 19).
const SZ_SKILL_SEP := 16
# Tray well padding (StyleBoxFlat content margins, includes the 3 px border).
# Visual pad from inner border to visible rim ≈ (15-3)+1.7 ≈ 14, matching the draft.
const SZ_SKILL_BAR_PAD := 15
# Content margins for live skill labels. v6 shells have no beige contact
# shadow; the 3D underside still makes the candy fill sit slightly above
# the texture center (~2–3 px at this size). A modest extra bottom margin
# keeps the typographic box in the fill's optical center. Side margins are
# only a safety inset — the long phrase now has room in the wider fill.
const SZ_SKILL_MARGIN_L := 10
const SZ_SKILL_MARGIN_R := 10
const SZ_SKILL_MARGIN_T := 6
const SZ_SKILL_MARGIN_B := 10
# 「回棋（每局 1）」is ~315 px at size 46, ~329 px with a 7 px outline, inside
# a ~362 px fill, so tracking can stay at 0. Kept as a hook if a future
# phrase runs long; do not tighten just to copy v5.
const SZ_SKILL_GLYPH_SPACING := 0
const SZ_SIDE := 280
const SZ_PILL_BORDER := 5
const SZ_SKILL_BORDER := 5

const PANEL_CREAM := Color("#F8E6C8")
const PANEL_CREAM_BORDER := Color("#E0C08A")
const AVATAR_RING := Color("#F6D7A0")
const AVATAR_EMPTY := Color("#E8C990")
const TRAY_CARD := Color("#F3D7B4")
const TRAY_CARD_BORDER := Color("#E2B98A")
const TRAY_WOOD := Color("#F3D7B4")
const TRAY_WOOD_DARK := Color("#E2B98A")
const SLOT_EMPTY := Color("#F6E4C8")
const SLOT_EMPTY_RIM := Color("#E2C49A")

## Student-uniform HUD busts (circular-cropped at runtime).
## Do not overwrite assets/ui/classic_hud_busts/*.jpg or the D0 locked drafts.
const STUDENT_BUST_DIR := "res://assets/ui/hud_student_busts_20261114/"
const CHAR_ART := {
	MangqiCornerCast.Id.JINJIN: STUDENT_BUST_DIR + "jinjin.png",
	MangqiCornerCast.Id.AJI: STUDENT_BUST_DIR + "aji.png",
	MangqiCornerCast.Id.LETIAN: STUDENT_BUST_DIR + "letian.png",
	MangqiCornerCast.Id.LONGGE: STUDENT_BUST_DIR + "longge.png",
}
## Shared AI opponent bust this round (超 Sai / 難 5 / Grok all use this).
const AI_BUST_PATH := STUDENT_BUST_DIR + "grok.png"
## 經典單人（及四人若正在顯示 AI 技能名）右側／AI 技能文案：全形問號 U+FF1F 三個，不可用。
const AI_SKILL_HIDDEN_LABEL := "？？？"
const COMPACT_BUST_PX := 40

const BG_ART_PATH := "res://assets/ui/classic_hud_chrome/Gemini-hud-bg-classic-blur.png"
const BG_ART_FALLBACK_PATH := "res://assets/ui/classic_hud_chrome/Gemini-hud-bg-classic.png"

## Classic-HUD display face only (源泉圓體 Heavy subset). Do not change Style C / project font.
const HUD_DISPLAY_FONT_PATH := "res://assets/fonts/mangqi-ui-yuan-heavy-subset.ttf"

## Gemini 3D candy button art (classic HUD only). Never slice Gemini-hud-layout-4.png.
const BTN_ART_RESIGN := "res://assets/ui/classic_hud_chrome/Gemini-hud-btn-resign.png"
const BTN_ART_DRAW := "res://assets/ui/classic_hud_chrome/Gemini-hud-btn-draw.png"
const BTN_ART_OPTIONS := "res://assets/ui/classic_hud_chrome/Gemini-hud-btn-options.png"
const BTN_ART_ACTION := "res://assets/ui/classic_hud_chrome/Gemini-hud-btn-action.png"
const SKILL_ART_ORANGE := "res://assets/ui/classic_hud_chrome/Gemini-hud-skill-shell-orange-v6.png"
const SKILL_ART_PURPLE := "res://assets/ui/classic_hud_chrome/Gemini-hud-skill-shell-purple-v6.png"
const SKILL_ART_TRAY := "res://assets/ui/classic_hud_chrome/Gemini-hud-skill-tray.png"

static var _bust_cache: Dictionary = {}
static var _ai_bust_cache: Dictionary = {}
static var _empty_slot_tex: Texture2D = null
static var _display_font: Font = null
static var _art_tex_cache: Dictionary = {}


static func apply_ui_font(ctrl: Control) -> void:
	MangqiArtTheme.apply_ui_font(ctrl)


static func display_font() -> Font:
	if _display_font != null:
		return _display_font
	if ResourceLoader.exists(HUD_DISPLAY_FONT_PATH):
		_display_font = load(HUD_DISPLAY_FONT_PATH) as Font
		if _display_font != null:
			return _display_font
	var abs_path := ProjectSettings.globalize_path(HUD_DISPLAY_FONT_PATH)
	if FileAccess.file_exists(abs_path):
		var ff := FontFile.new()
		var err: int = ff.load_dynamic_font(abs_path)
		if err == OK:
			_display_font = ff
	return _display_font


static func apply_display_font(ctrl: Control) -> void:
	if ctrl == null:
		return
	var f: Font = display_font()
	if f != null:
		ctrl.add_theme_font_override("font", f)
	else:
		apply_ui_font(ctrl)


## Rounded heavy face with optional (usually negative) glyph tracking for long skill phrases.
static func skill_label_font(glyph_spacing: int = 0) -> Font:
	var base: Font = display_font()
	if base == null or glyph_spacing == 0:
		return base
	var fv := FontVariation.new()
	fv.base_font = base
	fv.spacing_glyph = glyph_spacing
	return fv


static func load_chrome_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _art_tex_cache.has(path):
		return _art_tex_cache[path] as Texture2D
	var tex: Texture2D = _load_art_texture(path)
	if tex != null:
		_art_tex_cache[path] = tex
	return tex


static func texture_style(tex: Texture2D, modulate: Color = Color.WHITE) -> StyleBoxTexture:
	var st := StyleBoxTexture.new()
	st.texture = tex
	st.draw_center = true
	st.modulate_color = modulate
	# Keep the whole candy shape; do not 9-slice the highlight away.
	st.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	st.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return st


static func apply_art_button(btn: Button, tex: Texture2D, hide_baked_text: bool, font_size: int = 0, font_outline_w: int = 0, fg: Color = TEXT_FILL_WHITE, font_outline: Color = TEXT_OUTLINE, scale: float = 1.0) -> void:
	if btn == null or tex == null:
		return
	var normal := texture_style(tex)
	var hover := texture_style(tex, Color(1.06, 1.06, 1.06, 1))
	var press := texture_style(tex, Color(0.88, 0.88, 0.88, 1))
	# Keep candy colours when disabled (求和 is often not yet offerable).
	# Grey or alpha fades turn the yellow pill brown against the scenery.
	var disabled := texture_style(tex)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", press)
	btn.add_theme_stylebox_override("focus", normal)
	btn.add_theme_stylebox_override("disabled", disabled)
	# Baked-text art fills the hit box. Live skill labels use a slightly
	# larger bottom margin so the text sits in the optical center of the
	# candy fill (3D underside still sits below the fill; v6 shells have
	# no beige contact shadow).
	var sc: float = scale if scale > 0.0 else 1.0
	var ml: int = 0
	var mr: int = 0
	var mt: int = 0
	var mb: int = 0
	if not hide_baked_text:
		ml = maxi(0, int(round(float(SZ_SKILL_MARGIN_L) * sc)))
		mr = maxi(0, int(round(float(SZ_SKILL_MARGIN_R) * sc)))
		mt = maxi(0, int(round(float(SZ_SKILL_MARGIN_T) * sc)))
		mb = maxi(0, int(round(float(SZ_SKILL_MARGIN_B) * sc)))
	for key in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb: StyleBoxTexture = btn.get_theme_stylebox(key) as StyleBoxTexture
		if sb:
			sb.content_margin_left = ml
			sb.content_margin_right = mr
			sb.content_margin_top = mt
			sb.content_margin_bottom = mb
	if hide_baked_text:
		var clear := Color(1, 1, 1, 0)
		btn.add_theme_color_override("font_color", clear)
		btn.add_theme_color_override("font_hover_color", clear)
		btn.add_theme_color_override("font_pressed_color", clear)
		btn.add_theme_color_override("font_disabled_color", clear)
		btn.add_theme_constant_override("outline_size", 0)
	else:
		btn.add_theme_color_override("font_color", fg)
		btn.add_theme_color_override("font_hover_color", fg)
		btn.add_theme_color_override("font_pressed_color", fg)
		btn.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, 0.78))
		if font_size > 0:
			btn.add_theme_font_size_override("font_size", font_size)
		if font_outline_w > 0:
			btn.add_theme_color_override("font_outline_color", font_outline)
			btn.add_theme_constant_override("outline_size", font_outline_w)
		apply_display_font(btn)


static func pill_style(bg: Color, pressed: bool = false, radius: int = 26, border: Color = Color(0, 0, 0, 0), border_w: int = 0) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	var mul := 0.88 if pressed else 1.0
	st.bg_color = Color(bg.r * mul, bg.g * mul, bg.b * mul, bg.a)
	st.corner_radius_top_left = radius
	st.corner_radius_top_right = radius
	st.corner_radius_bottom_left = radius
	st.corner_radius_bottom_right = radius
	st.content_margin_left = 22
	st.content_margin_right = 22
	st.content_margin_top = 8
	st.content_margin_bottom = 10
	st.shadow_color = Color(0.18, 0.08, 0.03, 0.42)
	st.shadow_size = 10
	st.shadow_offset = Vector2(0, 4)
	if border_w > 0:
		st.border_color = border
		st.border_width_left = border_w
		st.border_width_right = border_w
		st.border_width_top = border_w
		st.border_width_bottom = border_w
	else:
		# Soft highlight rim so pills read as glossy, not flat chips.
		st.border_color = Color(1, 1, 1, 0.32)
		st.border_width_top = 2
		st.border_width_left = 1
		st.border_width_right = 1
		st.border_width_bottom = 0
	return st


static func apply_color_button(btn: Button, bg: Color, fg: Color = TEXT_ON_COLOR, radius: int = 26, font_size: int = 24, border: Color = Color(0, 0, 0, 0), border_w: int = 0, font_outline: Color = Color(0, 0, 0, 0), font_outline_w: int = 0) -> void:
	if btn == null:
		return
	var normal := pill_style(bg, false, radius, border, border_w)
	var hover := pill_style(bg.lightened(0.07), false, radius, border, border_w)
	var press := pill_style(bg, true, radius, border, border_w)
	var disabled := pill_style(Color(bg.r * 0.85, bg.g * 0.85, bg.b * 0.85, 0.82), false, radius, border, border_w)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", press)
	btn.add_theme_stylebox_override("focus", normal)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, 0.78))
	if font_size > 0:
		btn.add_theme_font_size_override("font_size", font_size)
	if font_outline_w > 0:
		btn.add_theme_color_override("font_outline_color", font_outline)
		btn.add_theme_constant_override("outline_size", font_outline_w)
	apply_ui_font(btn)


static func hud_scale(viewport_size: Vector2) -> float:
	if viewport_size.x <= 1.0 or viewport_size.y <= 1.0:
		return 1.0
	return minf(viewport_size.x / REF_SIZE.x, viewport_size.y / REF_SIZE.y)


static func apply_sticker_label(lbl: Label, fill: Color, outline: Color, font_size: int, outline_w: int) -> void:
	if lbl == null:
		return
	lbl.add_theme_color_override("font_color", fill)
	lbl.add_theme_color_override("font_outline_color", outline)
	lbl.add_theme_constant_override("outline_size", maxi(0, outline_w))
	if font_size > 0:
		lbl.add_theme_font_size_override("font_size", font_size)
	apply_display_font(lbl)


static func skill_bar_style(scale: float = 1.0) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#C48A4A")
	st.border_color = Color("#6A3A18")
	st.border_width_left = maxi(2, int(round(3.0 * scale)))
	st.border_width_right = st.border_width_left
	st.border_width_top = st.border_width_left
	st.border_width_bottom = st.border_width_left
	var r: int = maxi(18, int(round(28.0 * scale)))
	st.corner_radius_top_left = r
	st.corner_radius_top_right = r
	st.corner_radius_bottom_left = r
	st.corner_radius_bottom_right = r
	# Equal well pad so the flatter v6 pills sit snug and optically centered,
	# like the draft pair, with no white seam around the transparent rims.
	var m: int = maxi(8, int(round(float(SZ_SKILL_BAR_PAD) * scale)))
	st.content_margin_left = m
	st.content_margin_right = m
	st.content_margin_top = m
	st.content_margin_bottom = m
	st.shadow_color = Color(0.2, 0.08, 0.02, 0.35)
	st.shadow_size = maxi(4, int(round(8.0 * scale)))
	st.shadow_offset = Vector2(0, 3 * scale)
	return st


static func cream_plate_style(scale: float = 1.0) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.96, 0.88, 0.72, 0.88)
	st.border_color = Color(0.90, 0.80, 0.62, 0.55)
	st.border_width_left = 2
	st.border_width_right = 2
	st.border_width_top = 2
	st.border_width_bottom = 2
	var r: int = maxi(40, int(round(80.0 * scale)))
	st.corner_radius_top_left = r
	st.corner_radius_top_right = r
	st.corner_radius_bottom_left = r
	st.corner_radius_bottom_right = r
	st.shadow_color = Color(0.25, 0.12, 0.05, 0.18)
	st.shadow_size = maxi(4, int(round(8.0 * scale)))
	st.shadow_offset = Vector2(0, 2 * scale)
	return st


static func apply_menu_item(btn: BaseButton) -> void:
	if btn == null:
		return
	var empty := StyleBoxFlat.new()
	empty.bg_color = Color(0, 0, 0, 0)
	empty.content_margin_left = 12
	empty.content_margin_right = 12
	empty.content_margin_top = 6
	empty.content_margin_bottom = 6
	var hover := empty.duplicate()
	hover.bg_color = Color(1, 1, 1, 0.28)
	hover.corner_radius_top_left = 8
	hover.corner_radius_top_right = 8
	hover.corner_radius_bottom_left = 8
	hover.corner_radius_bottom_right = 8
	btn.add_theme_stylebox_override("normal", empty)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("focus", empty)
	btn.add_theme_color_override("font_color", TEXT_DARK)
	btn.add_theme_color_override("font_hover_color", TEXT_DARK)
	btn.add_theme_color_override("font_pressed_color", TEXT_DARK)
	btn.add_theme_color_override("font_disabled_color", TEXT_DISABLED)
	apply_ui_font(btn)


static func cream_panel_style() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = PANEL_CREAM
	st.border_color = PANEL_CREAM_BORDER
	st.border_width_left = 2
	st.border_width_right = 2
	st.border_width_top = 2
	st.border_width_bottom = 2
	st.corner_radius_top_left = 14
	st.corner_radius_top_right = 14
	st.corner_radius_bottom_left = 14
	st.corner_radius_bottom_right = 14
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	st.shadow_color = Color(0.35, 0.2, 0.08, 0.28)
	st.shadow_size = 6
	st.shadow_offset = Vector2(0, 2)
	return st


static func avatar_frame_style(empty: bool = false) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = AVATAR_EMPTY if empty else AVATAR_RING
	st.border_color = Color("#F4E2B8")
	st.border_width_left = 3
	st.border_width_right = 3
	st.border_width_top = 3
	st.border_width_bottom = 3
	st.corner_radius_top_left = 999
	st.corner_radius_top_right = 999
	st.corner_radius_bottom_left = 999
	st.corner_radius_bottom_right = 999
	return st


static func action_badge_style() -> StyleBoxFlat:
	var st := pill_style(BTN_ACTION, false, 22)
	st.content_margin_left = 16
	st.content_margin_right = 16
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	return st


static func tray_panel_style() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = TRAY_CARD
	st.border_color = TRAY_CARD_BORDER
	st.border_width_left = 2
	st.border_width_right = 2
	st.border_width_top = 2
	st.border_width_bottom = 2
	st.corner_radius_top_left = 18
	st.corner_radius_top_right = 18
	st.corner_radius_bottom_left = 18
	st.corner_radius_bottom_right = 18
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	st.shadow_color = Color(0.28, 0.14, 0.06, 0.28)
	st.shadow_size = 6
	st.shadow_offset = Vector2(0, 2)
	return st


static func load_background_art() -> Texture2D:
	# Prefer the v3 soft-focus plate; never overwrite the sharp v2 file.
	for path in [BG_ART_PATH, BG_ART_FALLBACK_PATH]:
		var tex := _load_art_texture(str(path))
		if tex != null:
			return tex
	return null


static func _load_art_texture(path: String) -> Texture2D:
	# Packaged assets only. Do not fall back to a Docs/ disk path (Web exports exclude Docs).
	# Prefer the threaded-preload cache so school/tournament enter does not sync-load large art.
	if path.is_empty():
		return null
	var cached: Texture2D = MangqiMatchAssetPreloader.get_cached(path)
	if cached != null:
		return cached
	if ResourceLoader.exists(path):
		MangqiMatchAssetPreloader.note_sync_load(path)
		var res: Resource = load(path)
		if res is Texture2D:
			MangqiMatchAssetPreloader.cache[path] = res
			return res as Texture2D
	return null


static var _ring_cache: Dictionary = {}


static func avatar_ring_texture(is_left: bool, size: int = 256) -> Texture2D:
	var key := "%s_%d" % ["L" if is_left else "R", size]
	if _ring_cache.has(key):
		return _ring_cache[key] as Texture2D
	# Left: pink-orange-green. Right: purple-blue. Matches the fourth-draft frames.
	var stops: Array = []
	if is_left:
		stops = [Color("#FF8AA8"), Color("#FFB44A"), Color("#6BCB5A"), Color("#FF8AA8")]
	else:
		stops = [Color("#8B6BFF"), Color("#5B8CFF"), Color("#C56BFF"), Color("#8B6BFF")]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := (size - 1) * 0.5
	var cy := (size - 1) * 0.5
	var r_out := size * 0.5 - 0.5
	var brown_w := maxf(3.0, size * 0.045)
	var band_w := maxf(10.0, size * 0.125)
	var r_in := r_out - brown_w * 2.0 - band_w
	var brown := Color("#5A2E12")
	for y in size:
		for x in size:
			var dx := float(x) - cx
			var dy := float(y) - cy
			var d := sqrt(dx * dx + dy * dy)
			if d > r_out or d < r_in:
				continue
			var col: Color
			if d >= r_out - brown_w or d <= r_in + brown_w:
				col = brown
			else:
				var ang := atan2(dy, dx)
				if ang < 0.0:
					ang += TAU
				var t: float = ang / TAU
				var seg: float = t * float(stops.size() - 1)
				var i0: int = clampi(int(seg), 0, stops.size() - 2)
				var f: float = seg - float(i0)
				col = (stops[i0] as Color).lerp(stops[i0 + 1] as Color, f)
			var edge := minf(r_out - d, d - r_in)
			if edge < 1.2:
				col.a = clampf(edge / 1.2, 0.0, 1.0)
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_ring_cache[key] = tex
	return tex


static var _action_tex_cache: Dictionary = {}


static func action_circle_texture(size: int = 256, color_side: int = -1) -> Texture2D:
	size = maxi(64, size)
	var key := "A_%d_%d" % [size, color_side]
	if _action_tex_cache.has(key):
		return _action_tex_cache[key] as Texture2D
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := (size - 1) * 0.5
	var cy := (size - 1) * 0.5
	var r_out := size * 0.5 - 0.5
	var brown_w := maxf(3.0, size * 0.045)
	var gold_w := maxf(6.0, size * 0.09)
	var r_fill := r_out - brown_w - gold_w
	var brown := Color("#5A2E12")
	var gold := ACTION_RIM
	var gold_hi := Color("#F6D56A")
	var fill := BTN_ACTION
	if color_side == int(MangqiPiece.ColorSide.RED):
		fill = ACTION_FILL_RED
		gold = ACTION_RIM_RED
		gold_hi = Color("#F2B0A8")
		brown = Color("#4A0C10")
	elif color_side == int(MangqiPiece.ColorSide.BLACK):
		fill = ACTION_FILL_BLACK
		gold = ACTION_RIM_BLACK
		gold_hi = Color("#C8C8D0")
		brown = Color("#0E0E10")
	var fill_hi := fill.lightened(0.22)
	var fill_lo := fill.darkened(0.10)
	if color_side == int(MangqiPiece.ColorSide.BLACK):
		fill_hi = fill.lightened(0.08)
		fill_lo = fill.darkened(0.06)
	elif color_side == int(MangqiPiece.ColorSide.RED):
		fill_hi = fill.lightened(0.16)
		fill_lo = fill.darkened(0.10)
	for y in size:
		for x in size:
			var dx := float(x) - cx
			var dy := float(y) - cy
			var d := sqrt(dx * dx + dy * dy)
			if d > r_out:
				continue
			var col: Color
			if d >= r_out - brown_w:
				col = brown
			elif d >= r_fill:
				var gt := (r_out - brown_w - d) / maxf(0.001, gold_w)
				col = gold_hi.lerp(gold, clampf(gt, 0.0, 1.0))
			else:
				var vy := clampf((dy / maxf(1.0, r_fill) + 1.0) * 0.5, 0.0, 1.0)
				col = fill_hi.lerp(fill_lo, vy)
				# Soft glossy highlight near the top.
				var hx := dx / maxf(1.0, r_fill)
				var hy := (dy + r_fill * 0.45) / maxf(1.0, r_fill * 0.7)
				var hi := 1.0 - clampf(hx * hx * 1.6 + hy * hy, 0.0, 1.0)
				if hi > 0.35:
					col = col.lerp(Color(1, 1, 1, 1), (hi - 0.35) * 0.55)
			var edge := r_out - d
			if edge < 1.2:
				col.a = clampf(edge / 1.2, 0.0, 1.0)
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_action_tex_cache[key] = tex
	return tex


static func action_label_fill(_color_side: int = -1) -> Color:
	# White / cream + outline so 「行動」stays readable on red, black, or the neutral fill.
	return TEXT_FILL_WHITE


static func apply_action_badge_look(badge: Control, color_side: int, font_size: int, outline_w: int) -> void:
	if badge == null:
		return
	var art := badge.get_node_or_null("art") as TextureRect
	if art:
		art.texture = action_circle_texture(512, color_side)
	var lab := badge.get_node_or_null("label") as Label
	if lab:
		lab.visible = true
		lab.text = "行動"
		apply_sticker_label(lab, action_label_fill(color_side), TEXT_OUTLINE, font_size, outline_w)


static func classic_skill_label(id: int) -> String:
	match id:
		MangqiCornerCast.Id.AJI:
			return "窺車"
		MangqiCornerCast.Id.JINJIN:
			return "棋力"
		MangqiCornerCast.Id.LETIAN:
			return "強運"
		MangqiCornerCast.Id.LONGGE:
			return "回棋（每局 1）"
		_:
			return ""


static func skill_is_usable(id: int) -> bool:
	return id == MangqiCornerCast.Id.AJI or id == MangqiCornerCast.Id.LONGGE


static func format_clock(sec: int) -> String:
	sec = maxi(0, sec)
	var m: int = int(sec / 60)
	var s: int = int(sec % 60)
	return "%02d:%02d" % [m, s]


static func rules_summary() -> String:
	return "\n".join([
		"鄰格翻／走／吃。不可吃暗。首步必須翻棋。",
		"執色由首翻決定：翻開紅子則你執紅、對方執黑；翻開黑子則你執黑、對方執紅；首翻後換手。",
		"勝：吃光對方／認輸／追遲三警判負。吃將不終局，僅材料。",
		"和：連續 40 無吃可提議；拒絕則重置連計；條件第 3 次達成則強制和。",
		"階級：將＞車＞馬＞炮＞士＞象＞卒；同級互吃；炮無特殊；卒可吃將／將不可吃卒。",
	])


static func ensure_audio_buses() -> void:
	_ensure_bus(BUS_MUSIC)
	_ensure_bus(BUS_SFX)


static func _ensure_bus(bus_name: String) -> int:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		return idx
	AudioServer.add_bus()
	idx = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	if AudioServer.get_bus_index("Master") >= 0:
		AudioServer.set_bus_send(idx, "Master")
	return idx


static func load_audio_prefs() -> Dictionary:
	var cfg := ConfigFile.new()
	cfg.load(CFG_PATH)
	var music: bool = bool(cfg.get_value(AUDIO_SECTION, AUDIO_MUSIC_KEY, true))
	var sfx: bool = bool(cfg.get_value(AUDIO_SECTION, AUDIO_SFX_KEY, true))
	return {"music": music, "sfx": sfx}


static func save_audio_prefs(music: bool, sfx: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(CFG_PATH)
	cfg.set_value(AUDIO_SECTION, AUDIO_MUSIC_KEY, music)
	cfg.set_value(AUDIO_SECTION, AUDIO_SFX_KEY, sfx)
	var err: int = cfg.save(CFG_PATH)
	if err != OK:
		push_warning("classic audio pref save failed: %s err=%s" % [CFG_PATH, err])


static func apply_audio_prefs(music: bool, sfx: bool) -> void:
	ensure_audio_buses()
	var mi: int = AudioServer.get_bus_index(BUS_MUSIC)
	var si: int = AudioServer.get_bus_index(BUS_SFX)
	if mi >= 0:
		AudioServer.set_bus_mute(mi, not music)
	if si >= 0:
		AudioServer.set_bus_mute(si, not sfx)


static func save_and_apply_audio(music: bool, sfx: bool) -> void:
	save_audio_prefs(music, sfx)
	apply_audio_prefs(music, sfx)


const DISPLAY_SECTION := "display"
const DISPLAY_FULLSCREEN_KEY := "prefer_fullscreen"
## Keep JS callback alive (web fullscreenchange).
static var _web_fs_cb: Variant = null
static var _web_fs_sync_btn: WeakRef = null


static func load_fullscreen_pref() -> bool:
	var cfg := ConfigFile.new()
	cfg.load(CFG_PATH)
	return bool(cfg.get_value(DISPLAY_SECTION, DISPLAY_FULLSCREEN_KEY, false))


static func save_fullscreen_pref(on: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(CFG_PATH)
	cfg.set_value(DISPLAY_SECTION, DISPLAY_FULLSCREEN_KEY, on)
	var err: int = cfg.save(CFG_PATH)
	if err != OK:
		push_warning("fullscreen pref save failed: %s err=%s" % [CFG_PATH, err])


static func is_fullscreen_active() -> bool:
	if OS.has_feature("web"):
		var v: Variant = JavaScriptBridge.eval(
			"(document.fullscreenElement || document.webkitFullscreenElement) ? true : false"
		)
		return bool(v)
	var mode: int = DisplayServer.window_get_mode()
	return (
		mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)


## Native: DisplayServer FULLSCREEN／WINDOWED. Web: requestFullscreen／exitFullscreen.
## Do not call window_set_size on the web path.
static func set_fullscreen(want: bool) -> void:
	save_fullscreen_pref(want)
	if OS.has_feature("web"):
		if want:
			JavaScriptBridge.eval(
				"(function(){var e=document.documentElement; if(e.requestFullscreen) e.requestFullscreen(); else if(e.webkitRequestFullscreen) e.webkitRequestFullscreen();})();"
			)
		else:
			JavaScriptBridge.eval(
				"(function(){if(document.exitFullscreen) document.exitFullscreen(); else if(document.webkitExitFullscreen) document.webkitExitFullscreen();})();"
			)
		return
	if want:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


## Re-apply saved prefer after home_flow layout (native only).
static func reapply_prefer_fullscreen_native() -> void:
	if OS.has_feature("web"):
		return
	if load_fullscreen_pref():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		# Caller may have just set WINDOWED + size; leave as-is unless we were fullscreen.
		pass


static func bind_web_fullscreen_sync(btn: CheckButton) -> void:
	if btn == null:
		return
	_web_fs_sync_btn = weakref(btn)
	if not OS.has_feature("web"):
		return
	if _web_fs_cb != null:
		return
	_web_fs_cb = JavaScriptBridge.create_callback(_on_web_fullscreen_change)
	var document: Variant = JavaScriptBridge.get_interface("document")
	if document != null:
		document.addEventListener("fullscreenchange", _web_fs_cb)
		document.addEventListener("webkitfullscreenchange", _web_fs_cb)


static func _on_web_fullscreen_change(_args: Array) -> void:
	if _web_fs_sync_btn == null:
		return
	var btn: CheckButton = _web_fs_sync_btn.get_ref() as CheckButton
	if btn == null:
		return
	var on: bool = is_fullscreen_active()
	btn.set_pressed_no_signal(on)
	save_fullscreen_pref(on)


static func empty_slot_texture(size: int = 64) -> Texture2D:
	if _empty_slot_tex != null:
		return _empty_slot_tex
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := (size - 1) * 0.5
	var cy := (size - 1) * 0.5
	var r_max := size * 0.46
	var r_in := size * 0.38
	for y in size:
		for x in size:
			var dx := float(x) - cx
			var dy := float(y) - cy
			var d := sqrt(dx * dx + dy * dy)
			if d <= r_max:
				if d >= r_in:
					var t := (d - r_in) / maxf(0.001, r_max - r_in)
					var c := SLOT_EMPTY_RIM.lerp(SLOT_EMPTY, 1.0 - t)
					c.a = 0.95
					img.set_pixel(x, y, c)
				else:
					var shade := 0.82 + 0.18 * (1.0 - d / r_in)
					img.set_pixel(x, y, Color(SLOT_EMPTY.r * shade, SLOT_EMPTY.g * shade, SLOT_EMPTY.b * shade, 0.92))
	_empty_slot_tex = ImageTexture.create_from_image(img)
	return _empty_slot_tex


static func load_circular_bust(id: int, out_size: int = 256) -> Texture2D:
	if not MangqiCornerCast.is_valid_id(id):
		return null
	var key := "%d_%d" % [id, out_size]
	if _bust_cache.has(key):
		return _bust_cache[key] as Texture2D
	var path := str(CHAR_ART.get(id, ""))
	var tex := _load_circular_from_path(path, out_size)
	if tex != null:
		_bust_cache[key] = tex
	return tex


## Shared Grok AI bust; cached separately from character busts. Missing file → null (no crash).
static func load_circular_ai_bust(out_size: int = 256) -> Texture2D:
	var key := "grok_%d" % out_size
	if _ai_bust_cache.has(key):
		return _ai_bust_cache[key] as Texture2D
	var tex := _load_circular_from_path(AI_BUST_PATH, out_size)
	if tex != null:
		_ai_bust_cache[key] = tex
	return tex


static func make_compact_bust_rect(px: int = COMPACT_BUST_PX) -> TextureRect:
	var bust := TextureRect.new()
	bust.custom_minimum_size = Vector2(px, px)
	bust.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bust.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bust.visible = false
	return bust


static func apply_compact_char_bust(bust: TextureRect, id: int) -> void:
	if bust == null:
		return
	var tex: Texture2D = load_circular_bust(id, 128)
	bust.texture = tex
	bust.visible = tex != null


static func apply_compact_ai_bust(bust: TextureRect) -> void:
	if bust == null:
		return
	var tex: Texture2D = load_circular_ai_bust(128)
	bust.texture = tex
	bust.visible = tex != null


static func _load_circular_from_path(path: String, out_size: int) -> Texture2D:
	var img := _image_from_resource_path(path)
	if img == null or img.is_empty():
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var cropped := _crop_plate_head(img)
	var circled := _circle_mask(cropped, out_size)
	return ImageTexture.create_from_image(circled)


## 512 already composition-cropped tournament busts: only apply the circular mask.
## Do not run _crop_plate_head again (that would cut heads on a tight square).
static var _tour_bust_cache: Dictionary = {}

static func load_circular_tournament_bust(id: String, out_size: int = 256) -> Texture2D:
	if id == "" or not MangqiTournamentOpponents.is_valid_id(id):
		return null
	var key := "%s_%d" % [id, out_size]
	if _tour_bust_cache.has(key):
		return _tour_bust_cache[key] as Texture2D
	var path := MangqiTournamentOpponents.bust_path(id)
	var img := _image_from_resource_path(path)
	if img == null or img.is_empty():
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var circled := _circle_mask(img, out_size)
	var tex := ImageTexture.create_from_image(circled)
	if tex != null:
		_tour_bust_cache[key] = tex
	return tex


## Safe at edit time: missing files return null and are not cached as hits.
static func _image_from_resource_path(path: String) -> Image:
	if path.is_empty():
		return null
	var cached: Texture2D = MangqiMatchAssetPreloader.get_cached(path)
	if cached != null:
		var cimg := cached.get_image()
		if cimg != null and not cimg.is_empty():
			return cimg
	var abs_path := ProjectSettings.globalize_path(path)
	var img := Image.new()
	if FileAccess.file_exists(abs_path):
		MangqiMatchAssetPreloader.note_sync_load(path)
		var err: int = img.load(abs_path)
		if err == OK and img != null and not img.is_empty():
			return img
	if ResourceLoader.exists(path):
		MangqiMatchAssetPreloader.note_sync_load(path)
		var res: Resource = load(path)
		if res is Texture2D:
			MangqiMatchAssetPreloader.cache[path] = res
			img = (res as Texture2D).get_image()
			if img != null and not img.is_empty():
				return img
	return null


static func _crop_plate_head(src: Image) -> Image:
	var w: int = src.get_width()
	var h: int = src.get_height()
	var minx: int = w
	var miny: int = h
	var maxx: int = 0
	var maxy: int = 0
	var step: int = 4
	var sumx := 0.0
	var sumy := 0.0
	var n := 0
	for y in range(0, h, step):
		for x in range(0, w, step):
			var c: Color = src.get_pixel(x, y)
			var lum: float = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			if lum < 0.78:
				if x < minx:
					minx = x
				if y < miny:
					miny = y
				if x > maxx:
					maxx = x
				if y > maxy:
					maxy = y
				# Prefer the upper half of ink (head) for the centroid.
				if y <= int(float(h) * 0.62):
					sumx += float(x)
					sumy += float(y)
					n += 1
	if maxx <= minx or maxy <= miny:
		minx = 0
		miny = 0
		maxx = w - 1
		maxy = h - 1
	var cx: int
	var cy: int
	if n > 0:
		cx = int(sumx / float(n))
		cy = int(sumy / float(n))
	else:
		cx = int((minx + maxx) * 0.5)
		cy = int(miny + (maxy - miny) * 0.35)
	var side: int = int(float(maxy - miny + 1) * 0.92)
	side = clampi(side, mini(w, h) / 2, mini(w, h))
	# Bias the square upward so the face stays in frame.
	var x0: int = cx - side / 2
	var y0: int = mini(cy - int(float(side) * 0.42), miny - 8)
	x0 = clampi(x0, 0, w - side)
	y0 = clampi(y0, 0, h - side)
	return src.get_region(Rect2i(x0, y0, side, side))


static func _circle_mask(src: Image, out_size: int) -> Image:
	if src.get_width() != out_size or src.get_height() != out_size:
		src = src.duplicate()
		src.resize(out_size, out_size, Image.INTERPOLATE_LANCZOS)
	var img := Image.create(out_size, out_size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := (out_size - 1) * 0.5
	var cy := (out_size - 1) * 0.5
	var r := out_size * 0.5 - 0.5
	for y in out_size:
		for x in out_size:
			var dx := float(x) - cx
			var dy := float(y) - cy
			var d := sqrt(dx * dx + dy * dy)
			if d <= r:
				var col: Color = src.get_pixel(x, y)
				var edge := r - d
				if edge < 1.25:
					col.a *= clampf(edge / 1.25, 0.0, 1.0)
				img.set_pixel(x, y, col)
	return img
