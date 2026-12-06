## Trial home → map → school frosting menu → character select → match.
## Official 16:9 stills as full-page art in a 1280×720 window (keep-aspect cover).
## 學校選單／選角用 Jacky 2026-11-14 圖三／圖四全頁正稿（按鈕與角色卡已畫在圖上）。
## 選單／選角不再疊 btn-confirm-green／btn-back-red，也不再程式疊白色角色卡。
## 地圖左上返回仍疊既有 btn-back-red（地圖官稿未畫返回）。
## Character-select 「確定」 launches the existing match APIs and switches the
## window to 1280×800 HUD. Does not change board/piece assets or HUD layout.
## Mode names: 立體盲棋 (體 = U+9AD4), 冚棋 (冚 = U+519A). 圖三「冚」外形近「凹」，不修圖、不改字。
extends Control

const FONT_PATH := "res://assets/fonts/mangqi-ui-yuan-heavy-subset.ttf"
const KAI_FONT_PATH := "res://assets/fonts/mangqi-ui-kai-subset.ttf"
const HOME_TEX_PATH := "res://assets/ui/home_map/Jacky-home-start-20261120.jpg"
const MAP_TEX_PATH := "res://assets/ui/home_map/Gemini-map-v4.png"
const MENU_TEX_PATH := "res://assets/ui/home_map/Jacky-school-menu-title-rim-try6-20261121.png"
const CHAR_TEX_PATH := "res://assets/ui/home_map/Jacky-school-char-20261114.png"
const PAIRING_TEX_PATH := "res://assets/ui/home_map/Jacky-four-pairing-20261120.jpg"
const BACK_TEX_PATH := "res://assets/ui/home_map/btn-back-red.png"
const CONFIRM_TEX_PATH := "res://assets/ui/home_map/btn-confirm-green.png"
const CHAR_PORTRAIT_PATHS: PackedStringArray = [
	"res://assets/ui/home_map/char-jinjin-full-alpha.png",
	"res://assets/ui/home_map/char-aji-full-alpha.png",
	"res://assets/ui/home_map/char-letian-full-alpha.png",
	"res://assets/ui/home_map/char-along-full-alpha.png",
]
const CHAR_NAMES: PackedStringArray = ["金金", "阿雞", "樂天", "阿隆哥"]
const CHAR_SKILLS: PackedStringArray = ["技能：棋力", "技能：窺車", "技能：強運", "技能：回棋"]
const CHAR_INTROS: PackedStringArray = [
	"介紹：他從不向棋盤借力，只憑算路把對手一步步逼入絕境。",
	"介紹：暗處裡他每局只有一次，卻能看穿一隻車藏在哪裡。",
	"介紹：運氣站在他這邊，常在對方大棋旁翻出自己的大子。",
	"介紹：走錯一步也不怕，每局一次把剛落的棋拉回上一手。",
]

const FLOW_SIZE := Vector2i(1280, 720)
const BATTLE_SIZE := Vector2i(1280, 800)

## Source-pixel boxes on the official 2752×1536 stills.
const CLICK_START_SRC := Rect2(1780, 1230, 820, 270)
const SCHOOL_SRC := Rect2(50, 530, 870, 950)
const XUEJIE_SRC := Rect2(1195, 835, 673, 435)
const QUANGANG_SRC := Rect2(1468, 255, 592, 503)
const GUOJI_SRC := Rect2(2110, 525, 585, 430)

## Top-left 返回 overlay on the map still only (Gemini-map-v4 has no back button painted).
const BACK_SRC := Rect2(71, 67, 337, 168)
## 圖四與新選單底圖已畫確定／返回：只用透明熱區，不再疊按鈕貼圖。
## 選單右側確定／返回：諸葛外緣量度加 8px 點擊餘裕；與「低」及面板不重疊。
const MENU_CONFIRM_SRC := Rect2(2289, 1073, 355, 160)
const MENU_BACK_SRC := Rect2(2273, 1278, 386, 186)
const CHAR_CONFIRM_SRC := Rect2(1904, 105, 340, 133)
const CHAR_BACK_SRC := Rect2(2321, 105, 346, 140)

## 對陣頁全畫底（Jacky 2026-11-20，2728×1536）。高亮用下列緊貼矩形；點擊熱區另加 PAIRING_HIT_PAD。
const PAIRING_COOP_SRC := Rect2(919, 418, 1086, 384)
const PAIRING_VERSUS_SRC := Rect2(922, 882, 1084, 378)
const PAIRING_CONFIRM_SRC := Rect2(2268, 1066, 376, 179)
const PAIRING_BACK_SRC := Rect2(2268, 1283, 376, 186)
const PAIRING_HIT_PAD := 8.0

const SOLO_SRC := Rect2(943, 379, 512, 181)
const DUO_SRC := Rect2(1501, 379, 512, 180)
const CLASSIC_SRC := Rect2(942, 692, 512, 179)
const FOUR_SRC := Rect2(1490, 692, 519, 189)
const STEREO_SRC := Rect2(942, 900, 516, 178)
const KAM_SRC := Rect2(1494, 899, 511, 185)
const HIGH_SRC := Rect2(875, 1225, 370, 178)
const MID_SRC := Rect2(1272, 1229, 361, 170)
const LOW_SRC := Rect2(1674, 1228, 368, 172)

## 圖四已畫四張角色卡（含名稱、技能、類型、介紹）。熱區對齊畫上的卡，勿蓋到右上確定／返回。
const JINJIN_SRC := Rect2(154, 358, 1180, 518)
const AJI_SRC := Rect2(1418, 357, 1180, 519)
const LETIAN_SRC := Rect2(155, 962, 1179, 507)
const ALONG_SRC := Rect2(1418, 963, 1180, 506)

const COL_HINT := Color(0.96, 0.90, 0.75, 1)
const COL_HINT_OUT := Color(0.35, 0.18, 0.07, 1)
const COL_SEL_FILL := Color(1.0, 0.95, 0.55, 0.16)
const COL_SEL_BORDER := Color(1.0, 0.88, 0.28, 0.95)
const COL_DIM := Color(0.10, 0.08, 0.07, 0.58)
const COL_CARD_FILL := Color(1.0, 1.0, 1.0, 0.90)
const COL_CARD_BORDER := Color(0.82, 0.85, 0.88, 0.95)
const COL_CARD_TEXT := Color(0.16, 0.10, 0.08, 1)

## 地圖學界賽／全港賽／國際賽提示（開 U+958B、發 U+767C、中 U+4E2D；勿寫「发」）。
const TOAST_IN_DEV := "開發中"

# Mode display names (art already paints these; do not overlay). Second item is 玩家對戰, not 玩家對陣.
const PAIRING_NAMES: PackedStringArray = ["玩家合作", "玩家對戰"]

enum Screen { HOME, MAP, SCHOOL, PAIRING, CHAR }
enum PairingChoice { COOP, VERSUS }
enum PlayerChoice { SOLO, DUO }
enum ModeChoice { CLASSIC, FOUR, STEREO, KAM }
enum DiffChoice { HIGH, MID, LOW }
enum CharChoice { JINJIN, AJI, LETIAN, ALONG }

var _font: FontFile
var _kai_font: FontFile
var _home_tex: Texture2D
var _map_tex: Texture2D
var _menu_tex: Texture2D
var _char_tex: Texture2D
var _pairing_tex: Texture2D
var _char_portrait_tex: Array[Texture2D] = []
var _back_tex: Texture2D
var _confirm_tex: Texture2D

var _art_layer: Control
var _art_tex: TextureRect
var _hot_click: Button
var _hot_school: Button
var _hot_xuejie: Button
var _hot_quangang: Button
var _hot_guoji: Button
var _back_sprite: TextureRect
var _hot_back: Button
var _confirm_sprite: TextureRect
var _confirm_btn: Button
var _confirm_dim: Panel
var _hint: Label

var _player_hots: Array[Button] = []
var _mode_hots: Array[Button] = []
var _diff_hots: Array[Button] = []
var _player_sel: Array[Panel] = []
var _mode_sel: Array[Panel] = []
var _diff_sel: Array[Panel] = []
var _diff_dim: Array[Panel] = []
var _char_hots: Array[Button] = []
var _char_sel: Array[Panel] = []
var _char_cards: Array[Panel] = []
var _char_portraits: Array[TextureRect] = []
var _char_names: Array[Label] = []
var _char_skills: Array[Label] = []
var _char_intros: Array[Label] = []

var _screen: int = Screen.HOME
var _player: int = PlayerChoice.SOLO
var _mode: int = ModeChoice.CLASSIC
var _diff: int = DiffChoice.MID
var _picked: Array[int] = []
var _pairing: int = PairingChoice.COOP
var _pairing_hots: Array[Button] = []
var _pairing_sel: Array[Panel] = []
var _hint_until_msec: int = 0
var _art_scale: float = 1.0
var _art_pos: Vector2 = Vector2.ZERO
var _battle_home: Control = null
var _tour: MangqiTournamentProgress = MangqiTournamentProgress.new()
var _tour_picking: bool = false
var _tour_event: int = -1
var _from_tournament: bool = false
var _loading: MangqiMatchLoadingOverlay = null
var _preloader: MangqiMatchAssetPreloader = null
var _pending_start: Dictionary = {}
var _waiting_stack_init: bool = false
var _lock_quangang: Control = null
var _lock_guoji: Control = null
var _tour_banner: Label = null
var _tour_rules: Label = null
var _lock_caption_quangang: Label = null
var _lock_caption_guoji: Label = null
var _notice_layer: Control = null
var _notice_label: Label = null
var _mid_layer: Control = null
var _mid_title: Label = null
var _mid_body: Label = null
var _mid_button: Button = null
var _result_layer: Control = null
var _result_title: Label = null
var _result_body: Label = null
var _tour_continuing: bool = false
var _loading_started_msec: int = 0
var _loading_shown: bool = false

func _ready() -> void:
	_ensure_flow_window()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = load(FONT_PATH) as FontFile
	_kai_font = load(KAI_FONT_PATH) as FontFile
	_apply_debug_river_query()
	_home_tex = load(HOME_TEX_PATH) as Texture2D
	_map_tex = load(MAP_TEX_PATH) as Texture2D
	_menu_tex = load(MENU_TEX_PATH) as Texture2D
	_char_tex = load(CHAR_TEX_PATH) as Texture2D
	_pairing_tex = load(PAIRING_TEX_PATH) as Texture2D
	# 圖四已含全身卡面，不再載入或疊程式裁切全身圖。
	_back_tex = load(BACK_TEX_PATH) as Texture2D
	_confirm_tex = load(CONFIRM_TEX_PATH) as Texture2D
	_build()
	_tour.load_from_disk()
	_show_home()
	_layout_art()

func _ensure_flow_window() -> void:
	var win := get_window()
	var on_web := OS.has_feature("web")
	if win:
		win.content_scale_size = FLOW_SIZE
		if not on_web:
			win.size = FLOW_SIZE
	if on_web:
		# Web canvas_resize_policy=2 already fills the browser; do not shrink
		# the canvas to 1280×720 CSS pixels. Keep logical scale size only.
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_nudge_web_canvas_resize()
		return
	# t620：選項「全螢幕」prefer 時不要強制 WINDOWED。
	if MangqiClassicHudChrome.load_fullscreen_pref():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(FLOW_SIZE)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_art()

func _process(_delta: float) -> void:
	if _hint.visible and Time.get_ticks_msec() >= _hint_until_msec:
		_hint.visible = false
	_poll_loading()

func _build() -> void:
	_art_layer = Control.new()
	_art_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_art_layer.clip_contents = true
	add_child(_art_layer)

	_art_tex = TextureRect.new()
	_art_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_art_layer.add_child(_art_tex)

	_hot_click = _make_hotspot()
	_hot_click.pressed.connect(_show_map)
	_hot_school = _make_hotspot()
	_hot_school.pressed.connect(_open_school)
	_hot_xuejie = _make_hotspot()
	_hot_xuejie.pressed.connect(func() -> void: _on_tournament(0))
	_hot_quangang = _make_hotspot()
	_hot_quangang.pressed.connect(func() -> void: _on_tournament(1))
	_hot_guoji = _make_hotspot()
	_hot_guoji.pressed.connect(func() -> void: _on_tournament(2))
	_lock_quangang = _make_lock_badge()
	_lock_guoji = _make_lock_badge()
	_tour_banner = Label.new()
	_tour_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tour_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	MangqiUx16Ui.apply_kai(_tour_banner, 22)
	_tour_banner.add_theme_color_override("font_color", COL_HINT)
	_tour_banner.add_theme_color_override("font_outline_color", COL_HINT_OUT)
	_tour_banner.add_theme_constant_override("outline_size", 6)
	_tour_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tour_banner.visible = false
	_art_layer.add_child(_tour_banner)
	_tour_rules = Label.new()
	_tour_rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tour_rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MangqiUx16Ui.apply_kai(_tour_rules, 16)
	_tour_rules.add_theme_color_override("font_color", COL_HINT)
	_tour_rules.add_theme_color_override("font_outline_color", COL_HINT_OUT)
	_tour_rules.add_theme_constant_override("outline_size", 5)
	_tour_rules.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tour_rules.visible = false
	_tour_rules.text = MangqiUx16Ui.RULES_SENTENCE
	_art_layer.add_child(_tour_rules)
	_lock_caption_quangang = _make_lock_caption("請先贏學界賽")
	_lock_caption_guoji = _make_lock_caption("請先贏全港賽")
	_build_notice_layer()
	_build_mid_layer()
	_build_result_layer()
	_loading = MangqiMatchLoadingOverlay.new()
	_loading.visible = false
	add_child(_loading)

	_player_hots = [
		_make_menu_hot(func() -> void: _on_player(PlayerChoice.SOLO)),
		_make_menu_hot(func() -> void: _on_player(PlayerChoice.DUO)),
	]
	_mode_hots = [
		_make_menu_hot(func() -> void: _on_mode(ModeChoice.CLASSIC)),
		_make_menu_hot(func() -> void: _on_mode(ModeChoice.FOUR)),
		_make_menu_hot(func() -> void: _on_mode(ModeChoice.STEREO)),
		_make_menu_hot(func() -> void: _on_mode(ModeChoice.KAM)),
	]
	_diff_hots = [
		_make_menu_hot(func() -> void: _on_diff(DiffChoice.HIGH)),
		_make_menu_hot(func() -> void: _on_diff(DiffChoice.MID)),
		_make_menu_hot(func() -> void: _on_diff(DiffChoice.LOW)),
	]
	_player_sel = [_make_sel_panel(), _make_sel_panel()]
	_mode_sel = [_make_sel_panel(), _make_sel_panel(), _make_sel_panel(), _make_sel_panel()]
	_diff_sel = [_make_sel_panel(), _make_sel_panel(), _make_sel_panel()]
	_diff_dim = [_make_dim_panel(), _make_dim_panel(), _make_dim_panel()]

	_char_hots = [
		_make_menu_hot(func() -> void: _on_char(CharChoice.JINJIN)),
		_make_menu_hot(func() -> void: _on_char(CharChoice.AJI)),
		_make_menu_hot(func() -> void: _on_char(CharChoice.LETIAN)),
		_make_menu_hot(func() -> void: _on_char(CharChoice.ALONG)),
	]
	_char_sel = [_make_sel_panel(), _make_sel_panel(), _make_sel_panel(), _make_sel_panel()]
	_pairing_hots = [
		_make_menu_hot(func() -> void: _on_pairing(PairingChoice.COOP)),
		_make_menu_hot(func() -> void: _on_pairing(PairingChoice.VERSUS)),
	]
	_pairing_sel = [_make_sel_panel(), _make_sel_panel()]

	_back_sprite = TextureRect.new()
	_back_sprite.texture = _back_tex
	_back_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_back_sprite.stretch_mode = TextureRect.STRETCH_SCALE
	_back_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_layer.add_child(_back_sprite)

	_hot_back = _make_hotspot()
	_hot_back.pressed.connect(_on_back)

	_confirm_sprite = TextureRect.new()
	_confirm_sprite.texture = _confirm_tex
	_confirm_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_confirm_sprite.stretch_mode = TextureRect.STRETCH_SCALE
	_confirm_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm_sprite.visible = false
	_art_layer.add_child(_confirm_sprite)

	_confirm_btn = _make_hotspot()
	_confirm_btn.pressed.connect(_on_confirm)
	_confirm_btn.visible = false

	# 選角未選滿時，只在畫上的「確定」上加半透明遮罩，不改底圖、不改返回。
	_confirm_dim = Panel.new()
	_confirm_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_dim.visible = false
	_confirm_dim.gui_input.connect(_on_confirm_dim_input)
	_art_layer.add_child(_confirm_dim)

	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	MangqiUx16Ui.apply_kai(_hint, 36)
	_hint.add_theme_color_override("font_color", COL_HINT)
	_hint.add_theme_color_override("font_outline_color", COL_HINT_OUT)
	_hint.add_theme_constant_override("outline_size", 8)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.visible = false
	_art_layer.add_child(_hint)


func _on_pairing(i: int) -> void:
	_pairing = clampi(i, 0, 1)
	_refresh_pairing_state()


func _refresh_pairing_state() -> void:
	if _pairing_sel.size() < 2:
		return
	for i in 2:
		_pairing_sel[i].visible = (_screen == Screen.PAIRING) and (i == _pairing)


func _set_pairing_visible(on: bool) -> void:
	for b in _pairing_hots:
		b.visible = on
		b.disabled = not on
	if not on:
		for p in _pairing_sel:
			p.visible = false
	else:
		_refresh_pairing_state()


func _open_pairing() -> void:
	_screen = Screen.PAIRING
	if _art_layer:
		_art_layer.visible = true
	_art_tex.texture = _pairing_tex
	_hot_click.visible = false
	_hot_click.disabled = true
	_set_map_hotspots(false)
	_set_menu_visible(false)
	_set_char_visible(false)
	_back_sprite.visible = false
	_confirm_sprite.visible = false
	_hot_back.visible = true
	_hot_back.disabled = false
	_confirm_btn.visible = true
	_confirm_btn.disabled = false
	_confirm_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_confirm_dim.visible = false
	_hint.visible = false
	_set_pairing_visible(true)
	_layout_art()
	_refresh_pairing_state()


func _hide_pairing() -> void:
	_set_pairing_visible(false)
	if _art_layer:
		_art_layer.visible = true


func _apply_debug_river_query() -> void:
	if not OS.has_feature("web"):
		return
	var raw := str(JavaScriptBridge.eval("(window.location && window.location.search) ? window.location.search : ''"))
	_apply_debug_river_search(raw)
	call_deferred("_apply_debug_shot_query", raw)


func _apply_debug_river_search(raw: String) -> void:
	var q := raw.strip_edges()
	if q.begins_with("?"):
		q = q.substr(1)
	var picked := ""
	for part in q.split("&"):
		var kv := part.split("=", true, 1)
		if kv.size() < 1:
			continue
		if str(kv[0]).strip_edges().to_lower() != "river":
			continue
		var v := str(kv[1] if kv.size() > 1 else "").strip_edges().to_lower()
		if v in ["chuhe", "chu", "楚河"]:
			picked = "楚河"
		elif v in ["hanjie", "han", "漢界"]:
			picked = "漢界"
	MangqiFourMatchRules.debug_force_divider = picked


func _make_hotspot() -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_color_override("font_color", Color(0, 0, 0, 0))
	b.add_theme_color_override("font_hover_color", Color(0, 0, 0, 0))
	b.add_theme_color_override("font_pressed_color", Color(0, 0, 0, 0))
	b.add_theme_stylebox_override("normal", _empty_style())
	b.add_theme_stylebox_override("hover", _empty_style())
	b.add_theme_stylebox_override("pressed", _empty_style())
	b.add_theme_stylebox_override("disabled", _empty_style())
	b.add_theme_stylebox_override("focus", _empty_style())
	_art_layer.add_child(b)
	return b

func _make_menu_hot(cb: Callable) -> Button:
	var b := _make_hotspot()
	b.pressed.connect(cb)
	b.visible = false
	return b

func _empty_style() -> StyleBoxEmpty:
	return StyleBoxEmpty.new()

func _make_sel_panel() -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.visible = false
	_art_layer.add_child(p)
	return p

func _make_dim_panel() -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_DIM
	sb.set_corner_radius_all(80)
	p.add_theme_stylebox_override("panel", sb)
	_art_layer.add_child(p)
	return p

func _src_size() -> Vector2:
	var tex := _art_tex.texture
	if tex != null:
		return Vector2(tex.get_width(), tex.get_height())
	return Vector2(2752, 1536)

func _layout_art() -> void:
	if _art_layer == null or _hot_back == null or _confirm_btn == null or _confirm_sprite == null or _confirm_dim == null:
		return
	var view := size
	if view.x <= 1.0 or view.y <= 1.0:
		return
	var src := _src_size()
	# Keep-aspect COVER: official stills are 2752×1536 (slightly wider than 16:9).
	var scale := maxf(view.x / src.x, view.y / src.y)
	var art_sz := src * scale
	_art_scale = scale
	_art_pos = (view - art_sz) * 0.5

	_art_layer.position = Vector2.ZERO
	_art_layer.size = view
	_art_tex.position = _art_pos
	_art_tex.size = art_sz

	# 首頁整頁可點進地圖；地圖／選單／選角不可整頁點穿。
	if _screen == Screen.HOME:
		_hot_click.position = Vector2.ZERO
		_hot_click.size = view
	else:
		_place_src(_hot_click, CLICK_START_SRC)
	_place_src(_hot_school, SCHOOL_SRC)
	_place_src(_hot_xuejie, XUEJIE_SRC)
	_place_src(_hot_quangang, QUANGANG_SRC)
	_place_src(_hot_guoji, GUOJI_SRC)
	# 地圖才疊返回貼圖；選單／選角只用透明熱區對齊畫上的按鈕。
	_place_src(_back_sprite, BACK_SRC)
	if _screen == Screen.CHAR:
		_place_src(_hot_back, CHAR_BACK_SRC)
		_place_src(_confirm_btn, CHAR_CONFIRM_SRC)
		_place_src(_confirm_dim, CHAR_CONFIRM_SRC)
		_style_confirm_dim(_confirm_dim)
	elif _screen == Screen.SCHOOL:
		_place_src(_hot_back, MENU_BACK_SRC)
		_place_src(_confirm_btn, MENU_CONFIRM_SRC)
		_place_src(_confirm_dim, MENU_CONFIRM_SRC)
		_style_confirm_dim(_confirm_dim)
	elif _screen == Screen.PAIRING:
		# Do not use MENU_*_SRC (those are 2752-wide school-menu coordinates).
		_place_src(_hot_back, _hit_src(PAIRING_BACK_SRC))
		_place_src(_confirm_btn, _hit_src(PAIRING_CONFIRM_SRC))
		_place_src(_confirm_dim, PAIRING_CONFIRM_SRC)
		_style_confirm_dim(_confirm_dim)
	else:
		_place_src(_hot_back, BACK_SRC)
		_place_src(_confirm_btn, MENU_CONFIRM_SRC)
		_place_src(_confirm_dim, MENU_CONFIRM_SRC)

	var player_src: Array[Rect2] = [SOLO_SRC, DUO_SRC]
	var mode_src: Array[Rect2] = [CLASSIC_SRC, FOUR_SRC, STEREO_SRC, KAM_SRC]
	var diff_src: Array[Rect2] = [HIGH_SRC, MID_SRC, LOW_SRC]
	var char_src: Array[Rect2] = [JINJIN_SRC, AJI_SRC, LETIAN_SRC, ALONG_SRC]
	for i in 2:
		_place_src(_player_hots[i], player_src[i])
		_place_src(_player_sel[i], player_src[i])
		_style_sel(_player_sel[i])
	for i in 4:
		_place_src(_mode_hots[i], mode_src[i])
		_place_src(_mode_sel[i], mode_src[i])
		_style_sel(_mode_sel[i])
		_place_src(_char_hots[i], char_src[i])
		_place_src(_char_sel[i], char_src[i])
		_style_sel_card(_char_sel[i])
	for i in 3:
		_place_src(_diff_hots[i], diff_src[i])
		_place_src(_diff_sel[i], diff_src[i])
		_style_sel(_diff_sel[i])
		_place_src(_diff_dim[i], diff_src[i])
		_style_dim(_diff_dim[i])
	if _pairing_hots.size() >= 2 and _pairing_sel.size() >= 2:
		var pairing_src: Array[Rect2] = [PAIRING_COOP_SRC, PAIRING_VERSUS_SRC]
		for i in 2:
			_place_src(_pairing_hots[i], _hit_src(pairing_src[i]))
			_place_src(_pairing_sel[i], pairing_src[i])
			_style_sel(_pairing_sel[i])

	_hint.position = Vector2(view.x * 0.5 - 300, view.y - 96)
	_hint.size = Vector2(600, 72)
	_place_lock_badge(_lock_quangang, QUANGANG_SRC)
	_place_lock_badge(_lock_guoji, GUOJI_SRC)
	_place_lock_caption(_lock_caption_quangang, QUANGANG_SRC)
	_place_lock_caption(_lock_caption_guoji, GUOJI_SRC)
	# Left of painted 「角色」 (center) and below 盲棋樂; do not overlap the title or 確定／返回.
	# Source art is 2752×1536; cards start at y=357. Use source boxes then map through art scale.
	if _tour_banner:
		var bsrc := Rect2(36, 72, 980, 96)
		_tour_banner.position = bsrc.position * _art_scale + _art_pos
		_tour_banner.size = bsrc.size * _art_scale
		_tour_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if _tour_rules:
		var rsrc := Rect2(36, 172, 980, 170)
		_tour_rules.position = rsrc.position * _art_scale + _art_pos
		_tour_rules.size = rsrc.size * _art_scale
		_tour_rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_refresh_map_locks()

func _style_sel(p: Panel) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_SEL_FILL
	sb.border_color = COL_SEL_BORDER
	sb.border_width_left = 5
	sb.border_width_top = 5
	sb.border_width_right = 5
	sb.border_width_bottom = 5
	var rad := maxi(8, int(round(p.size.y * 0.5)))
	sb.set_corner_radius_all(rad)
	p.add_theme_stylebox_override("panel", sb)

func _build_char_cards() -> void:
	_char_cards.clear()
	_char_portraits.clear()
	_char_names.clear()
	_char_skills.clear()
	_char_intros.clear()
	for i in 4:
		var card := Panel.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.visible = false
		_art_layer.add_child(card)
		_char_cards.append(card)

		var portrait := TextureRect.new()
		if i < _char_portrait_tex.size():
			portrait.texture = _char_portrait_tex[i]
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(portrait)
		_char_portraits.append(portrait)

		var name_l := Label.new()
		name_l.text = CHAR_NAMES[i]
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_l.add_theme_font_override("font", _font)
		name_l.add_theme_color_override("font_color", COL_CARD_TEXT)
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(name_l)
		_char_names.append(name_l)

		var skill_l := Label.new()
		skill_l.text = CHAR_SKILLS[i]
		skill_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		skill_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		skill_l.add_theme_font_override("font", _font)
		skill_l.add_theme_color_override("font_color", COL_CARD_TEXT)
		skill_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(skill_l)
		_char_skills.append(skill_l)

		var intro_l := Label.new()
		intro_l.text = CHAR_INTROS[i]
		intro_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		intro_l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		intro_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		intro_l.add_theme_font_override("font", _font)
		intro_l.add_theme_color_override("font_color", COL_CARD_TEXT)
		intro_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(intro_l)
		_char_intros.append(intro_l)


func _layout_char_card(i: int, src: Rect2) -> void:
	if i >= _char_cards.size():
		return
	var card := _char_cards[i]
	_place_src(card, src)
	_style_char_card(card)
	var pad := maxf(10.0, card.size.y * 0.055)
	var portrait_w := card.size.x * 0.34
	var portrait := _char_portraits[i]
	portrait.position = Vector2(pad, pad)
	portrait.size = Vector2(portrait_w, card.size.y - pad * 2.0)
	var text_x := pad + portrait_w + pad * 0.55
	var text_w := maxf(8.0, card.size.x - text_x - pad)
	var name_y := pad * 0.65
	var name_h := card.size.y * 0.22
	_char_names[i].position = Vector2(text_x, name_y)
	_char_names[i].size = Vector2(text_w, name_h)
	_char_names[i].add_theme_font_size_override("font_size", maxi(18, int(round(card.size.y * 0.155))))
	var skill_h := card.size.y * 0.155
	_char_skills[i].position = Vector2(text_x, name_y + name_h)
	_char_skills[i].size = Vector2(text_w, skill_h)
	_char_skills[i].add_theme_font_size_override("font_size", maxi(12, int(round(card.size.y * 0.085))))
	# Skill's next line is the intro; no blank row in between.
	var intro_y := name_y + name_h + skill_h
	_char_intros[i].position = Vector2(text_x, intro_y)
	_char_intros[i].size = Vector2(text_w, maxf(8.0, card.size.y - intro_y - pad))
	_char_intros[i].add_theme_font_size_override("font_size", maxi(11, int(round(card.size.y * 0.075))))


func _style_char_card(p: Panel) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_CARD_FILL
	sb.border_color = COL_CARD_BORDER
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	var rad := maxi(16, int(round(p.size.y * 0.12)))
	sb.set_corner_radius_all(rad)
	sb.shadow_color = Color(0.10, 0.12, 0.16, 0.22)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 2)
	p.add_theme_stylebox_override("panel", sb)


func _style_sel_card(p: Panel) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_SEL_FILL
	sb.border_color = COL_SEL_BORDER
	sb.border_width_left = 6
	sb.border_width_top = 6
	sb.border_width_right = 6
	sb.border_width_bottom = 6
	sb.set_corner_radius_all(28)
	p.add_theme_stylebox_override("panel", sb)

func _style_dim(p: Panel) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_DIM
	var rad := maxi(8, int(round(p.size.y * 0.5)))
	sb.set_corner_radius_all(rad)
	p.add_theme_stylebox_override("panel", sb)

func _style_confirm_dim(p: Panel) -> void:
	if p == null:
		return
	var sb := StyleBoxFlat.new()
	# 半透明遮罩蓋在畫上的「確定」上，表示未選滿時不可用；不改底圖顏色。
	sb.bg_color = Color(0.10, 0.08, 0.07, 0.52)
	var rad := maxi(16, int(round(p.size.y * 0.5)))
	sb.set_corner_radius_all(rad)
	p.add_theme_stylebox_override("panel", sb)

func _place_src(b: Control, src: Rect2) -> void:
	b.position = src.position * _art_scale + _art_pos
	b.size = src.size * _art_scale

func _hit_src(src: Rect2) -> Rect2:
	# ~8px click slack around a tight painted capsule; must not overlap a neighbour.
	var p := PAIRING_HIT_PAD
	return Rect2(src.position - Vector2(p, p), src.size + Vector2(p * 2.0, p * 2.0))

func _set_map_hotspots(on: bool) -> void:
	_hot_school.visible = on
	_hot_school.disabled = not on
	_hot_xuejie.visible = on
	_hot_xuejie.disabled = not on
	_hot_quangang.visible = on
	_hot_quangang.disabled = not on
	_hot_guoji.visible = on
	_hot_guoji.disabled = not on

func _set_menu_visible(on: bool) -> void:
	for b in _player_hots + _mode_hots + _diff_hots:
		b.visible = on
	if _screen == Screen.SCHOOL:
		_confirm_sprite.visible = false
		_confirm_btn.visible = on
		_confirm_btn.disabled = not on
		_confirm_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_confirm_dim.visible = false
	_refresh_menu_state()
	if not on:
		for p in _player_sel + _mode_sel + _diff_sel + _diff_dim:
			p.visible = false

func _set_char_visible(on: bool) -> void:
	for b in _char_hots:
		b.visible = on
		b.disabled = not on
	if _tour_banner:
		_tour_banner.visible = on and (_tour_picking or _tour_continuing)
	if _tour_rules:
		_tour_rules.visible = on and (_tour_picking or _tour_continuing)
	if on:
		_confirm_sprite.visible = false
		_back_sprite.visible = false
		_confirm_btn.visible = true
		_refresh_char_state()
		_refresh_tour_banner()
	else:
		if _screen != Screen.SCHOOL:
			_confirm_sprite.visible = false
			_confirm_btn.visible = false
			_confirm_btn.disabled = true
			_confirm_dim.visible = false
		if _tour_rules and _screen != Screen.CHAR:
			_tour_rules.visible = false
		_refresh_char_state()
		for p in _char_sel:
			p.visible = false

func _on_player(i: int) -> void:
	if i != _player:
		_picked.clear()
	_player = i
	_refresh_menu_state()

func _on_mode(i: int) -> void:
	_mode = i
	_refresh_menu_state()

func _on_diff(i: int) -> void:
	if _player != PlayerChoice.SOLO:
		return
	_diff = i
	_refresh_menu_state()

func _on_char(i: int) -> void:
	if _screen != Screen.CHAR:
		return
	var cap := _char_cap()
	if i in _picked:
		_picked.erase(i)
	elif _picked.size() < cap:
		_picked.append(i)
	else:
		_picked.pop_front()
		_picked.append(i)
	_refresh_char_state()

func _refresh_menu_state() -> void:
	if _screen != Screen.SCHOOL:
		return
	var duo := _player == PlayerChoice.DUO
	for i in 2:
		_player_sel[i].visible = i == _player
	for i in 4:
		_mode_sel[i].visible = i == _mode
	for i in 3:
		_diff_sel[i].visible = (not duo) and i == _diff
		_diff_dim[i].visible = duo
		_diff_hots[i].disabled = duo
		_diff_hots[i].mouse_default_cursor_shape = Control.CURSOR_ARROW if duo else Control.CURSOR_POINTING_HAND

func _refresh_char_state() -> void:
	if _screen != Screen.CHAR:
		return
	for i in 4:
		_char_sel[i].visible = i in _picked
	var cap := 1 if _player == PlayerChoice.SOLO else 2
	var ready: bool = _picked.size() >= cap
	_confirm_btn.disabled = not ready
	_confirm_dim.visible = not ready
	_confirm_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if ready else Control.CURSOR_ARROW

func _on_back() -> void:
	if _screen == Screen.CHAR:
		if _tour_picking or _tour_continuing:
			_tour_picking = false
			_tour_continuing = false
			_tour_event = -1
			_show_map()
		elif _player == PlayerChoice.DUO and _mode == ModeChoice.FOUR:
			_open_pairing()
		else:
			_open_school()
	elif _screen == Screen.PAIRING:
		_hide_pairing()
		_open_school()
	elif _screen == Screen.SCHOOL:
		_close_school()
	else:
		_show_home()

func _show_home() -> void:
	_hide_pairing()
	_screen = Screen.HOME
	_art_tex.texture = _home_tex
	_hot_click.visible = true
	_hot_click.disabled = false
	_set_map_hotspots(false)
	_set_menu_visible(false)
	_set_char_visible(false)
	_back_sprite.visible = false
	_hot_back.visible = false
	_hot_back.disabled = true
	_confirm_sprite.visible = false
	_confirm_btn.visible = false
	_confirm_dim.visible = false
	_hint.visible = false
	_layout_art()

func _show_map() -> void:
	_hide_pairing()
	_screen = Screen.MAP
	_art_tex.texture = _map_tex
	_hot_click.visible = false
	_hot_click.disabled = true
	_set_map_hotspots(true)
	_set_menu_visible(false)
	_set_char_visible(false)
	_back_sprite.visible = true
	_hot_back.visible = true
	_hot_back.disabled = false
	_confirm_sprite.visible = false
	_confirm_btn.visible = false
	_confirm_dim.visible = false
	_hint.visible = false
	_tour_picking = false
	_layout_art()
	_refresh_map_locks()
	if _tour.active and _tour.settled:
		_show_tournament_result()

func _open_school() -> void:
	# 學校是練習區，一直可進。大賽結果卡蓋住地圖時不開選單。
	# 不准再用「請先完成進行中的%s」擋學校。
	if _result_layer != null and _result_layer.visible:
		return
	# 清掉續打／選角旗標，避免「續打選角→回地圖→進學校」仍按大賽開局。
	_tour_picking = false
	_tour_continuing = false
	_from_tournament = false
	_hide_pairing()
	_screen = Screen.SCHOOL
	_art_tex.texture = _menu_tex
	_hot_click.visible = false
	_hot_click.disabled = true
	_set_map_hotspots(false)
	_set_char_visible(false)
	_back_sprite.visible = false
	_confirm_sprite.visible = false
	_hot_back.visible = true
	_hot_back.disabled = false
	_hint.visible = false
	_set_menu_visible(true)
	_layout_art()

func _open_char() -> void:
	_hide_notice()
	_hide_pairing()
	_screen = Screen.CHAR
	_art_tex.texture = _char_tex
	_hot_click.visible = false
	_hot_click.disabled = true
	_set_map_hotspots(false)
	_set_menu_visible(false)
	_set_char_visible(true)
	_back_sprite.visible = false
	_confirm_sprite.visible = false
	_hot_back.visible = true
	_hot_back.disabled = false
	_hint.visible = false
	_layout_art()

func _close_school() -> void:
	_show_map()

func _toast(msg: String) -> void:
	_hint.text = msg
	_hint.visible = true
	_hint_until_msec = Time.get_ticks_msec() + 1400

func _on_confirm() -> void:
	if _screen == Screen.SCHOOL:
		if _player == PlayerChoice.DUO and _mode == ModeChoice.FOUR:
			_open_pairing()
		else:
			_open_char()
	elif _screen == Screen.PAIRING:
		_hide_pairing()
		_open_char()
	elif _screen == Screen.CHAR:
		_try_start_match()


func _char_cap() -> int:
	if _tour_picking or _tour_continuing:
		return 1
	return 1 if _player == PlayerChoice.SOLO else 2


func _try_start_match() -> void:
	if _screen != Screen.CHAR:
		return
	if _picked.size() < _char_cap():
		_show_notice(MangqiUx16Ui.PICK_CHAR_PROMPT)
		return
	_launch_existing_match()


func _launch_existing_match() -> void:
	var id_a: int = int(_picked[0])
	var id_b: int = int(_picked[1]) if _picked.size() >= 2 else -1
	var mode: int = _mode
	var duo: bool = _player == PlayerChoice.DUO
	var diff: int = _diff
	var pairing: int = _pairing if (duo and mode == ModeChoice.FOUR) else -1
	if _tour_picking or _tour_continuing:
		if _tour_picking:
			if not _tour.start_event(_tour_event, id_a):
				_show_notice(_tour.lock_reason(_tour_event))
				return
		_tour_picking = false
		_tour_continuing = false
		_from_tournament = true
		mode = _tour.current_mode()
		duo = false
		diff = MangqiTournamentProgress.difficulty_for_event(_tour.event_id)
		id_b = -1
		pairing = -1
	else:
		_from_tournament = false
	_begin_loaded_launch(mode, duo, diff, id_a, id_b, pairing)


func _return_from_match() -> void:
	_free_battle_home()
	_ensure_flow_window()
	if _art_layer:
		_art_layer.visible = true
	if _from_tournament:
		_from_tournament = false
		_show_map()
	else:
		_open_school()


func _ensure_battle_window() -> void:
	var win := get_window()
	var on_web := OS.has_feature("web")
	if win:
		win.content_scale_size = BATTLE_SIZE
		if not on_web:
			win.size = BATTLE_SIZE
	if on_web:
		# Same as flow: never window_set_size / win.size on web, or the canvas
		# shrinks to 1280×800 until the browser fires a resize (e.g. rotate).
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_nudge_web_canvas_resize()
		return
	# t620：對局中選項切全螢幕後，進下一局也不要被強制 WINDOWED。
	if MangqiClassicHudChrome.load_fullscreen_pref():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(BATTLE_SIZE)
	size = Vector2(BATTLE_SIZE)


func _nudge_web_canvas_resize() -> void:
	# Trigger canvas_resize_policy=2 immediately; do not wait for a user rotate.
	JavaScriptBridge.eval("window.dispatchEvent(new Event('resize'));")
	call_deferred("_nudge_web_canvas_resize_deferred")


func _nudge_web_canvas_resize_deferred() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.dispatchEvent(new Event('resize'));")


## Used by the 1280×720 screenshot script.
func debug_show_home() -> void:
	_show_home()

func debug_show_map() -> void:
	_show_map()

func debug_open_school() -> void:
	if _screen != Screen.MAP and _screen != Screen.SCHOOL:
		_show_map()
	_open_school()

func debug_set_player(i: int) -> void:
	_on_player(i)

func debug_open_char() -> void:
	if _screen != Screen.SCHOOL:
		debug_open_school()
	_open_char()

func debug_select_char(i: int) -> void:
	if _screen != Screen.CHAR:
		debug_open_char()
	# Force-add without toggling off if already picked.
	if i in _picked:
		return
	_on_char(i)

func debug_clear_chars() -> void:
	_picked.clear()
	_refresh_char_state()

func debug_close_char() -> void:
	_open_school()

func debug_close_school() -> void:
	_close_school()


func debug_confirm_ready() -> bool:
	return _picked.size() >= _char_cap()


func debug_confirm_disabled() -> bool:
	return _confirm_btn != null and _confirm_btn.disabled


func debug_press_confirm() -> void:
	_on_confirm()


func debug_start_match() -> void:
	_try_start_match()


func debug_return_from_match() -> void:
	_return_from_match()


func debug_press_tournament(which: int) -> void:
	# 0 學界賽、1 全港賽、2 國際賽。未解鎖時說明要先贏哪一場，不再只閃「開發中」。
	if _screen != Screen.MAP:
		_show_map()
	_on_tournament(which)


func debug_hot_click_rect() -> Rect2:
	return Rect2(_hot_click.position, _hot_click.size)


func debug_confirm_dim_visible() -> bool:
	return _confirm_dim != null and _confirm_dim.visible



func _debug_query_value(raw: String, key: String) -> String:
	var q := raw.strip_edges()
	if q.begins_with("?"):
		q = q.substr(1)
	for part in q.split("&"):
		var kv := part.split("=", true, 1)
		if kv.size() >= 1 and str(kv[0]).strip_edges() == key:
			return str(kv[1] if kv.size() > 1 else "").strip_edges()
	return ""


func _apply_debug_shot_query(raw: String) -> void:
	# Acceptance screenshots only. No query → normal title flow.
	var shot := _debug_query_value(raw, "shot")
	if shot == "":
		return
	_apply_debug_river_search(raw)
	var pairing_s := _debug_query_value(raw, "pairing")
	var pairing := 0
	if pairing_s.is_valid_int():
		pairing = int(pairing_s)
	pairing = clampi(pairing, 0, 1)
	if shot == "pairing":
		debug_open_pairing()
		_on_pairing(pairing)
		return
	if shot == "battle":
		debug_start_four_duo_battle(pairing)
		return


func debug_start_four_duo_battle(pairing: int) -> void:
	debug_open_pairing()
	_on_pairing(clampi(pairing, 0, 1))
	_hide_pairing()
	_open_char()
	debug_clear_chars()
	debug_select_char(0)
	debug_select_char(1)
	_try_start_match()

func debug_open_pairing() -> void:
	if _screen != Screen.SCHOOL:
		debug_open_school()
	debug_set_player(PlayerChoice.DUO)
	_on_mode(ModeChoice.FOUR)
	_open_pairing()


func debug_set_pairing(i: int) -> void:
	if _screen != Screen.PAIRING:
		debug_open_pairing()
	_on_pairing(i)


func debug_force_river(label: String) -> void:
	var v := label.strip_edges()
	if v in ["chuhe", "chu", "楚河"]:
		MangqiFourMatchRules.debug_force_divider = "楚河"
	elif v in ["hanjie", "han", "漢界"]:
		MangqiFourMatchRules.debug_force_divider = "漢界"
	else:
		MangqiFourMatchRules.debug_force_divider = ""


func _make_lock_badge() -> Control:
	var wrap := Control.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.visible = false
	_art_layer.add_child(wrap)
	var pan := Panel.new()
	pan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.05, 0.62)
	sb.set_corner_radius_all(14)
	pan.add_theme_stylebox_override("panel", sb)
	wrap.add_child(pan)
	var lab := Label.new()
	lab.name = "LockLabel"
	lab.text = "鎖"
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	MangqiUx16Ui.apply_kai(lab, 28)
	lab.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75, 1))
	lab.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.04, 1))
	lab.add_theme_constant_override("outline_size", 6)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(lab)
	return wrap


func _place_lock_badge(badge: Control, src: Rect2) -> void:
	if badge == null:
		return
	# Small badge at the top-right of the hotspot; does not replace the map bitmap.
	var pos := src.position * _art_scale + _art_pos
	var sz := src.size * _art_scale
	var side := maxf(44.0, minf(sz.x, sz.y) * 0.22)
	badge.position = Vector2(pos.x + sz.x - side - 6.0, pos.y + 6.0)
	badge.size = Vector2(side, side)


func _refresh_map_locks() -> void:
	var on_map := _screen == Screen.MAP
	if _lock_quangang:
		_lock_quangang.visible = on_map and (not _tour.is_unlocked(MangqiTournamentProgress.EventId.QUANGANG))
	if _lock_guoji:
		_lock_guoji.visible = on_map and (not _tour.is_unlocked(MangqiTournamentProgress.EventId.GUOJI))
	if _lock_caption_quangang:
		_lock_caption_quangang.visible = on_map and (not _tour.is_unlocked(MangqiTournamentProgress.EventId.QUANGANG))
	if _lock_caption_guoji:
		_lock_caption_guoji.visible = on_map and (not _tour.is_unlocked(MangqiTournamentProgress.EventId.GUOJI))


func _refresh_tour_banner() -> void:
	var show := _screen == Screen.CHAR and (_tour_picking or _tour_continuing)
	if _tour_banner == null:
		return
	if not show:
		_tour_banner.visible = false
		if _tour_rules:
			_tour_rules.visible = false
		return
	var eid: int = _tour_event
	if eid < 0 and _tour.active:
		eid = _tour.event_id
	# 畫面只寫高／中／低，不寫引擎名。模式名冚棋 U+519A。不用「→」。
	_tour_banner.text = MangqiUx16Ui.char_banner_text(_tour, eid, _tour_continuing)
	_tour_banner.visible = true
	if _tour_rules:
		_tour_rules.text = MangqiUx16Ui.RULES_SENTENCE
		_tour_rules.visible = true


func _on_tournament(which: int) -> void:
	if _screen != Screen.MAP and _result_layer != null and _result_layer.visible:
		return
	if _tour.active and _tour.settled:
		_show_tournament_result()
		return
	if _tour.active and not _tour.settled:
		if which != _tour.event_id:
			_show_notice("請先完成進行中的%s" % MangqiTournamentProgress.event_name(_tour.event_id))
			return
		_open_continue_char()
		return
	if not _tour.is_unlocked(which):
		_show_notice(_tour.lock_reason(which))
		return
	_tour_event = which
	_tour_picking = true
	_tour_continuing = false
	_player = PlayerChoice.SOLO
	_picked.clear()
	_open_char()
	_refresh_tour_banner()


func _begin_loaded_launch(mode: int, duo: bool, diff: int, id_a: int, id_b: int, pairing: int) -> void:
	_ensure_battle_window()
	if _art_layer:
		_art_layer.visible = false
	if _result_layer:
		_result_layer.visible = false
	if _mid_layer:
		_mid_layer.visible = false
	if _notice_layer:
		_notice_layer.visible = false
	_pending_start = {
		"mode": mode,
		"duo": duo,
		"diff": diff,
		"id_a": id_a,
		"id_b": id_b,
		"pairing": pairing,
		"tournament": _from_tournament,
	}
	_loading_started_msec = Time.get_ticks_msec()
	_loading_shown = false
	# Do not flash the overlay when confirm-to-playable is under ~0.3s.
	if _loading:
		_loading.visible = false
	MangqiMatchAssetPreloader.prefer_deferred_stack = int(mode) == ModeChoice.STEREO
	_preloader = MangqiMatchAssetPreloader.new()
	_preloader.start_for_mode(int(mode))
	_waiting_stack_init = false
	# If everything is already cached, poll may finish immediately.
	if _preloader.poll():
		_finish_loaded_launch()


func _poll_loading() -> void:
	if _preloader != null and not _preloader.is_finished():
		_preloader.poll()
		_maybe_show_loading(_preloader.progress())
		if _preloader.is_finished():
			_finish_loaded_launch()
		return
	if _waiting_stack_init:
		_maybe_show_loading(1.0)
		if _loading and _loading_shown:
			_loading.set_title(MangqiUx16Ui.LOADING_STACK_PREP)
			_loading.set_progress(1.0)
		if _stack_heavy_failed():
			_waiting_stack_init = false
			MangqiMatchAssetPreloader.prefer_deferred_stack = false
			_notify_stack_board_state()
			_hide_loading()
		elif _stack_heavy_ready():
			_waiting_stack_init = false
			MangqiMatchAssetPreloader.prefer_deferred_stack = false
			_notify_stack_board_state()
			_hide_loading()


func _stack_match_board():
	if _battle_home == null or not is_instance_valid(_battle_home):
		return null
	var ui = _battle_home.get("_stack_match_ui") if _battle_home else null
	if ui == null:
		return null
	return ui.get("_board") if ui else null


func _notify_stack_board_state() -> void:
	if _battle_home == null or not is_instance_valid(_battle_home):
		return
	var ui = _battle_home.get("_stack_match_ui") if _battle_home else null
	if ui and ui.has_method("notify_board_playable"):
		ui.notify_board_playable()


func _stack_heavy_failed() -> bool:
	var board = _stack_match_board()
	if board == null:
		return false
	return not bool(board.get("board_init_ok"))


func _stack_heavy_ready() -> bool:
	var board = _stack_match_board()
	if board == null:
		return false
	# board_init_ok == false 是失敗，不得當成可下。
	return bool(board.get("board_init_ok")) and bool(board.get("heavy_init_done"))


func _finish_loaded_launch() -> void:
	if _pending_start.is_empty():
		return
	if _loading:
		_loading.set_progress(1.0)
	var mode: int = int(_pending_start.get("mode", 0))
	var duo: bool = bool(_pending_start.get("duo", false))
	var diff: int = int(_pending_start.get("diff", 1))
	var id_a: int = int(_pending_start.get("id_a", 0))
	var id_b: int = int(_pending_start.get("id_b", -1))
	var pairing: int = int(_pending_start.get("pairing", -1))
	var is_tour: bool = bool(_pending_start.get("tournament", false))
	_ensure_battle_home(is_tour)
	if is_tour:
		var n_opp := 2 if int(mode) == ModeChoice.FOUR else 1
		var ids: PackedStringArray = _tour.ensure_opponents(n_opp)
		_battle_home.school_flow_opponent_ids = ids
	else:
		_battle_home.school_flow_opponent_ids = PackedStringArray()
	_battle_home.start_school_flow_match(mode, duo, diff, id_a, id_b, pairing)
	_apply_tournament_hud()
	_pending_start.clear()
	_preloader = null
	if mode == ModeChoice.STEREO and MangqiMatchAssetPreloader.prefer_deferred_stack:
		_waiting_stack_init = true
		_maybe_show_loading(1.0)
		if _loading and _loading_shown:
			_loading.set_title(MangqiUx16Ui.LOADING_STACK_PREP)
			_loading.set_progress(1.0)
		if _stack_heavy_failed():
			_waiting_stack_init = false
			MangqiMatchAssetPreloader.prefer_deferred_stack = false
			_notify_stack_board_state()
			_hide_loading()
		elif _stack_heavy_ready():
			_waiting_stack_init = false
			MangqiMatchAssetPreloader.prefer_deferred_stack = false
			_notify_stack_board_state()
			_hide_loading()
		return
	MangqiMatchAssetPreloader.prefer_deferred_stack = false
	_hide_loading()


func _ensure_battle_home(is_tour: bool) -> void:
	if _battle_home != null and is_instance_valid(_battle_home):
		_battle_home.school_flow_tournament = is_tour
		_battle_home.school_flow_return = _return_from_match
		_connect_tournament_advance()
		return
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	_battle_home = home_script.new()
	_battle_home.skip_boot_home = true
	_battle_home.school_flow_return = _return_from_match
	_battle_home.school_flow_tournament = is_tour
	_battle_home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_battle_home)
	_connect_tournament_advance()


func _connect_tournament_advance() -> void:
	if _battle_home == null or not is_instance_valid(_battle_home):
		return
	if _battle_home.has_meta("tour_advance_connected"):
		return
	_battle_home.set_meta("tour_advance_connected", true)
	if _battle_home.has_signal("tournament_advance"):
		_battle_home.tournament_advance.connect(_on_tournament_advance)


func _on_tournament_advance(result: String) -> void:
	# 學校練習局終局／認輸／中途離開不得記入大賽。
	if _battle_home == null or not bool(_battle_home.get("school_flow_tournament")):
		return
	var code := MangqiTournamentProgress.GameResult.LOSS
	if result == "win":
		code = MangqiTournamentProgress.GameResult.WIN
	elif result == "draw":
		code = MangqiTournamentProgress.GameResult.DRAW
	_tour.record_result(code)
	_from_tournament = true
	_hide_loading()
	if _tour.settled:
		_show_tournament_result()
		return
	if _tour.in_tiebreak and _tour.results.size() == MangqiTournamentProgress.RR_COUNT:
		_show_mid_card(true)
		return
	_show_mid_card(false)


func _maybe_show_loading(progress: float) -> void:
	var elapsed := Time.get_ticks_msec() - _loading_started_msec
	if (not _loading_shown) and elapsed < 300:
		return
	if not _loading_shown:
		_show_loading()
		_loading_shown = true
	if _loading:
		_loading.set_progress(progress)


func _show_loading() -> void:
	if _loading == null:
		_loading = MangqiMatchLoadingOverlay.new()
		add_child(_loading)
	_loading.set_title(MangqiUx16Ui.LOADING_TITLE)
	_loading.visible = true
	_loading.move_to_front()


func _hide_loading() -> void:
	_loading_shown = false
	if _loading:
		_loading.visible = false


func _free_battle_home() -> void:
	if _battle_home != null and is_instance_valid(_battle_home):
		_battle_home.school_flow_return = Callable()
		_battle_home.queue_free()
		_battle_home = null


func _build_result_layer() -> void:
	_result_layer = Control.new()
	_result_layer.visible = false
	_result_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_result_layer.z_index = 180
	add_child(_result_layer)
	var dim := ColorRect.new()
	dim.color = MangqiUx16Ui.opaque_dim_color()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_result_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_layer.add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", MangqiUx16Ui.cream_card_style())
	card.custom_minimum_size = Vector2(560, 0)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)
	_result_title = Label.new()
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MangqiUx16Ui.apply_kai(_result_title, 30)
	_result_title.add_theme_color_override("font_color", Color(0.28, 0.10, 0.06))
	box.add_child(_result_title)
	_result_body = Label.new()
	_result_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MangqiUx16Ui.apply_kai(_result_body, 18)
	_result_body.add_theme_color_override("font_color", Color(0.22, 0.10, 0.06))
	box.add_child(_result_body)
	var close := Button.new()
	close.text = "關閉"
	close.custom_minimum_size = Vector2(160, 44)
	close.focus_mode = Control.FOCUS_NONE
	MangqiUx16Ui.apply_match_action_button(close)
	close.pressed.connect(_on_tournament_result_close)
	box.add_child(close)


func _show_tournament_result() -> void:
	if _result_layer == null:
		_build_result_layer()
	if _mid_layer:
		_mid_layer.visible = false
	_result_title.text = _tour.result_title()
	_result_body.text = _tour.result_body()
	_result_layer.visible = true
	_result_layer.move_to_front()


func _on_tournament_result_close() -> void:
	if _result_layer:
		_result_layer.visible = false
	_tour.clear_active()
	_from_tournament = false
	_free_battle_home()
	_ensure_flow_window()
	if _art_layer:
		_art_layer.visible = true
	_show_map()


func _make_lock_caption(text: String) -> Label:
	var lab := Label.new()
	lab.text = text
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	MangqiUx16Ui.apply_kai(lab, 16)
	lab.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75, 1))
	lab.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.03, 1))
	lab.add_theme_constant_override("outline_size", 5)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.visible = false
	_art_layer.add_child(lab)
	return lab


func _place_lock_caption(lab: Label, src: Rect2) -> void:
	if lab == null:
		return
	var pos := src.position * _art_scale + _art_pos
	var sz := src.size * _art_scale
	lab.position = Vector2(pos.x - 24.0, pos.y + sz.y + 2.0)
	lab.size = Vector2(sz.x + 48.0, 28.0)


func _on_confirm_dim_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if _screen == Screen.CHAR and _picked.size() < _char_cap():
			_show_notice(MangqiUx16Ui.PICK_CHAR_PROMPT)


func _open_continue_char() -> void:
	_tour_continuing = true
	_tour_picking = false
	_tour_event = _tour.event_id
	_from_tournament = true
	_player = PlayerChoice.SOLO
	_picked.clear()
	if _tour.char_id >= 0:
		_picked.append(_tour.char_id)
	_open_char()
	_refresh_tour_banner()


func _apply_tournament_hud() -> void:
	if _battle_home == null or not is_instance_valid(_battle_home):
		return
	# 只在這局確是大賽入口時畫小條，不准因 _tour.active 而畫在學校練習局上。
	var text := ""
	if bool(_battle_home.get("school_flow_tournament")):
		text = MangqiUx16Ui.hud_bar_text(_tour)
	if _battle_home.has_method("set_tournament_hud"):
		_battle_home.set_tournament_hud(text)


func _build_notice_layer() -> void:
	_notice_layer = Control.new()
	_notice_layer.visible = false
	_notice_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_notice_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_notice_layer.z_index = 190
	add_child(_notice_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.04, 0.03, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_hide_notice()
	)
	_notice_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_notice_layer.add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", MangqiUx16Ui.cream_card_style())
	card.custom_minimum_size = Vector2(420, 140)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)
	_notice_label = Label.new()
	_notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MangqiUx16Ui.apply_kai(_notice_label, 22)
	_notice_label.add_theme_color_override("font_color", Color(0.28, 0.10, 0.06))
	v.add_child(_notice_label)
	var close := Button.new()
	close.text = "關閉"
	close.custom_minimum_size = Vector2(120, 44)
	close.focus_mode = Control.FOCUS_NONE
	MangqiUx16Ui.apply_match_action_button(close)
	close.pressed.connect(_hide_notice)
	v.add_child(close)


func _show_notice(msg: String) -> void:
	if _notice_layer == null:
		_build_notice_layer()
	if _notice_label:
		_notice_label.text = msg
	# Also keep hint text for debug_last_toast, but do not auto-hide.
	if _hint:
		_hint.text = msg
		_hint.visible = false
	_hint_until_msec = 0
	_notice_layer.visible = true
	_notice_layer.move_to_front()


func _hide_notice() -> void:
	if _notice_layer:
		_notice_layer.visible = false


func _build_mid_layer() -> void:
	_mid_layer = Control.new()
	_mid_layer.visible = false
	_mid_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mid_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_mid_layer.z_index = 185
	add_child(_mid_layer)
	var dim := ColorRect.new()
	dim.color = MangqiUx16Ui.opaque_dim_color()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_mid_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mid_layer.add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", MangqiUx16Ui.cream_card_style())
	card.custom_minimum_size = Vector2(520, 200)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)
	_mid_title = Label.new()
	_mid_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MangqiUx16Ui.apply_kai(_mid_title, 26)
	_mid_title.add_theme_color_override("font_color", Color(0.28, 0.10, 0.06))
	v.add_child(_mid_title)
	_mid_body = Label.new()
	_mid_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mid_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MangqiUx16Ui.apply_kai(_mid_body, 18)
	_mid_body.add_theme_color_override("font_color", Color(0.22, 0.10, 0.06))
	v.add_child(_mid_body)
	_mid_button = Button.new()
	_mid_button.custom_minimum_size = Vector2(200, 44)
	_mid_button.focus_mode = Control.FOCUS_NONE
	MangqiUx16Ui.apply_match_action_button(_mid_button)
	_mid_button.pressed.connect(_on_mid_button)
	v.add_child(_mid_button)


func _show_mid_card(tiebreak: bool) -> void:
	if _mid_layer == null:
		_build_mid_layer()
	if _result_layer:
		_result_layer.visible = false
	if tiebreak:
		_mid_title.text = MangqiUx16Ui.TIEBREAK_TITLE
		_mid_body.text = MangqiUx16Ui.TIEBREAK_BODY
		_mid_button.text = MangqiUx16Ui.TIEBREAK_BUTTON
	else:
		_mid_title.text = "本局結果"
		_mid_body.text = MangqiUx16Ui.midcard_body(_tour)
		_mid_button.text = MangqiUx16Ui.midcard_button(_tour)
	MangqiUx16Ui.apply_match_action_button(_mid_button)
	_mid_layer.visible = true
	_mid_layer.move_to_front()


func _on_mid_button() -> void:
	if _mid_layer:
		_mid_layer.visible = false
	if _tour.settled:
		_show_tournament_result()
		return
	var mode: int = _tour.current_mode()
	var diff: int = MangqiTournamentProgress.difficulty_for_event(_tour.event_id)
	_begin_loaded_launch(mode, false, diff, _tour.char_id, -1, -1)


func debug_tournament() -> MangqiTournamentProgress:
	return _tour


func debug_loading_visible() -> bool:
	return _loading != null and _loading.visible


func debug_loading_progress() -> float:
	if _loading and _loading._bar:
		return float(_loading._bar.value) / 100.0
	return MangqiMatchAssetPreloader.last_progress


func debug_lock_visible(which: int) -> bool:
	if which == 1:
		return _lock_quangang != null and _lock_quangang.visible
	if which == 2:
		return _lock_guoji != null and _lock_guoji.visible
	return false


func debug_last_toast() -> String:
	if _notice_layer != null and _notice_layer.visible and _notice_label:
		return str(_notice_label.text)
	return str(_hint.text) if _hint else ""


func debug_result_visible() -> bool:
	return _result_layer != null and _result_layer.visible


func debug_result_body() -> String:
	return str(_result_body.text) if _result_body else ""


func debug_tour_banner_text() -> String:
	return str(_tour_banner.text) if _tour_banner else ""


func debug_tour_rules_text() -> String:
	return str(_tour_rules.text) if _tour_rules else ""


func debug_notice_visible() -> bool:
	return _notice_layer != null and _notice_layer.visible


func debug_notice_text() -> String:
	return str(_notice_label.text) if _notice_label else ""


func debug_dismiss_notice() -> void:
	_hide_notice()


func debug_lock_caption_text(which: int) -> String:
	if which == 1 and _lock_caption_quangang:
		return str(_lock_caption_quangang.text)
	if which == 2 and _lock_caption_guoji:
		return str(_lock_caption_guoji.text)
	return ""


func debug_lock_caption_visible(which: int) -> bool:
	if which == 1:
		return _lock_caption_quangang != null and _lock_caption_quangang.visible
	if which == 2:
		return _lock_caption_guoji != null and _lock_caption_guoji.visible
	return false


func debug_midcard_visible() -> bool:
	return _mid_layer != null and _mid_layer.visible


func debug_midcard_title() -> String:
	return str(_mid_title.text) if _mid_title else ""


func debug_midcard_body() -> String:
	return str(_mid_body.text) if _mid_body else ""


func debug_midcard_button() -> String:
	return str(_mid_button.text) if _mid_button else ""


func debug_press_midcard() -> void:
	_on_mid_button()

