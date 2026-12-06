## Home / login shell per Docs/LOGIN_UI.md. Boot → Home; Start → match UI; guest can open leaderboard.
extends Control

enum AuthMode { REGISTER, LOGIN }

var accounts: MangqiAccountService
var _mode: AuthMode = AuthMode.REGISTER
var _busy: bool = false

# Root panels
var _home_root: Control
var _match_host: Control
var _leaderboard_panel: Control
var _settings_panel: Control
var _setup_panel: Control
var _character_select_panel: Control
var _character_select_cards: Array[PanelContainer] = []
var _character_select_button: Button
var _character_select_label: Label
var _mode_select_panel: Control
var _four_setup_panel: Control
var _four_setup_mode_pvai: Button
var _four_setup_mode_pvp: Button
var _four_setup_diff: OptionButton
var _four_setup_diff_row: HBoxContainer
var _four_setup_b_box: VBoxContainer
var _four_setup_a_info: Label
var _four_setup_b_user: LineEdit
var _four_setup_b_pass: LineEdit
var _four_setup_seat2_user: LineEdit  # player-right (PR)
var _four_setup_seat2_pass: LineEdit
var _four_setup_seat3_user: LineEdit  # opp-right (OR)
var _four_setup_seat3_pass: LineEdit
var _four_setup_error: Label
var _four_cast_seats: Array = ["", "", "", ""]  # usernames per seat
var _four_setup_match_mode: int = 0  # 0=PvAI 1=PvP
var _four_match_ui: Control = null
var _stack_setup_panel: Control
var _stack_setup_mode_pvai: Button
var _stack_setup_mode_hotseat: Button
var _stack_setup_match_mode: int = 0  # 0=PvAI 1=Hotseat
var _stack_setup_b_box: VBoxContainer
var _stack_setup_a_info: Label
var _stack_setup_b_user: LineEdit
var _stack_setup_b_pass: LineEdit
var _stack_setup_error: Label
var _stack_match_ui: Control = null
var _StackMainUiScript: Script
var _kam_setup_panel: Control
var _kam_setup_mode_pvai: Button
var _kam_setup_mode_hotseat: Button
var _kam_setup_match_mode: int = 0  # 0=PvAI 1=Hotseat
var _kam_setup_diff: OptionButton
var _kam_setup_diff_row: HBoxContainer
var _kam_setup_b_box: VBoxContainer
var _kam_setup_a_info: Label
var _kam_setup_b_user: LineEdit
var _kam_setup_b_pass: LineEdit
var _kam_setup_error: Label
var _kam_setup_hint: Label
var _kam_setup_no_cast_label: Label
var _kam_match_ui: Control = null
var _KamMainUiScript: Script
var _four_cast_panel: Control
var _four_cast_title: Label
var _four_cast_note: Label
var _four_cast_error: Label
var _four_cast_grid: GridContainer
var _four_cast_step: int = 0
var _four_cast_ids: Array = [-1, -1, -1, -1]
var _four_cast_level: MangqiFourMatchSession.AiLevel = MangqiFourMatchSession.AiLevel.MID
var _four_cast_mode: MangqiFourMatchSession.Mode = MangqiFourMatchSession.Mode.PVAI
var _four_cast_player_b: String = ""
var _four_cast_rng := RandomNumberGenerator.new()
var _FourMainUiScript: Script

# Match setup
var _setup_mode_pvai: Button
var _setup_mode_pvp: Button
var _setup_diff: OptionButton
var _setup_diff_row: HBoxContainer
var _setup_hidden_hint: Label
var _setup_b_box: VBoxContainer
var _setup_a_info: Label
var _setup_b_user: LineEdit
var _setup_b_pass: LineEdit
var _setup_b_char_row: HBoxContainer
var _setup_start_btn: Button
var _setup_error: Label
var _setup_match_mode: int = 0  # 0=PvAI 1=PvP

# Account widgets
var _auth_box: VBoxContainer
var _btn_new: Button
var _btn_existing: Button
var _user_edit: LineEdit
var _pass_edit: LineEdit
var _confirm_btn: Button
var _error_label: Label
var _logged_box: VBoxContainer
var _user_label: Label
var _rating_label: Label
var _logout_btn: Button
var _start_btn: Button
var _need_login_hint: Label

# Leaderboard
var _lb_list: VBoxContainer
var _lb_empty: Label
var _lb_web_hint: Label

## HTML/Web: skip login gate; smoke may set force_web_guest without a Web export.
var force_web_guest: bool = false
## home_flow 選角「確定」進入對局時設為 true，避免先閃舊封面。
var skip_boot_home: bool = false
## 對局「回主頁」時交回 home_flow（1280×720 學校選單），不要落到舊登入封面。
var school_flow_return: Callable = Callable()
## Set by home_flow for map tournaments (single-player vs AI, no 新對局, close advances).
var school_flow_tournament: bool = false
var school_flow_opponent_ids: PackedStringArray = PackedStringArray()
var _tournament_hud_text: String = ""
signal tournament_advance(result)
var _mode_stack_btn: Button

# Match
var _match_ui: Control = null
var _MainUiScript: Script

# Character selection is a dedicated post-login screen, not part of login artwork.
var selected_character_id: int = MangqiCornerCast.DEFAULT_ID
var selected_character_b_id: int = -1
var _bg_tex: TextureRect
## §封面主選單：左下三鍵熱區（開始遊戲／排行榜／設定）；一人登入層仍用；二人 overlay 暫留但封面無入口
var _cover_menu: Control
var _solo_login_wrap: Control
var _duo_login_panel: Control
var _duo_a_user: LineEdit
var _duo_a_pass: LineEdit
var _duo_b_user: LineEdit
var _duo_b_pass: LineEdit
var _duo_error: Label
var _duo_a_info: Label
var _duo_logout_btn: Button
var _pending_cover_flow: int = 0  # 0=none 1=solo after login 2=duo
## 封面熱區座標對齊 viewport 1280×800（專案 window；主角封面圖 1280×800 經 STRETCH_SCALE 1:1 滿屏）
const COVER_ART_W: float = 1280.0
const COVER_ART_H: float = 800.0
## 左下三鍵 viewport px：(x0,y0,x1,y1) 上→下：開始／排行／設定（畫家統一；定稿 x,y,w,h=(50,430|498|566,300,52) gap=16，Y±5 點擊容差）
const COVER_HOTSPOTS := [
	[50.0, 425.0, 350.0, 487.0],  # 開始遊戲 (50,430,300,52) ±5
	[50.0, 493.0, 350.0, 555.0],  # 排行榜 (50,498,300,52) ±5
	[50.0, 561.0, 350.0, 623.0],  # 設定 (50,566,300,52) ±5
]

## 封面主角（設定→變更主角）；三鍵熱區座標不變
const COVER_SETTINGS_PATH := "user://mangqi_ui.cfg"
const COVER_SETTINGS_SECTION := "cover"
const COVER_PROTAGONIST_KEY := "protagonist_id"
const COVER_PROTAGONIST_PATHS := {
	MangqiCornerCast.Id.JINJIN: "res://assets/ui/login_cover_protagonist_jinjin.jpg",
	MangqiCornerCast.Id.AJI: "res://assets/ui/login_cover_protagonist_aji.jpg",
	MangqiCornerCast.Id.LETIAN: "res://assets/ui/login_cover_protagonist_letian.jpg",
	MangqiCornerCast.Id.LONGGE: "res://assets/ui/login_cover_protagonist_along.jpg",
}
var _cover_protagonist_id: int = MangqiCornerCast.DEFAULT_ID
var _protagonist_panel: Control
var _protagonist_cards: Array[PanelContainer] = []
var _protagonist_label: Label

# Individual Xu Beihong-style character plates used by the post-login skill select.
const CHARACTER_ART_PATHS := {
	MangqiCornerCast.Id.JINJIN: "res://assets/ui/characters/jinjin.jpg",
	MangqiCornerCast.Id.AJI: "res://assets/ui/characters/aji.jpg",
	MangqiCornerCast.Id.LETIAN: "res://assets/ui/characters/letian.jpg",
	MangqiCornerCast.Id.LONGGE: "res://assets/ui/characters/longge.jpg",
}

func _ready() -> void:
	MangqiArtTheme.ensure_ui_font()
	accounts = MangqiAccountService.new()
	_MainUiScript = load("res://scripts/ui/main_ui.gd")
	_FourMainUiScript = load("res://scripts/ui/four_main_ui.gd")
	_StackMainUiScript = load("res://scripts/ui/stack_main_ui.gd")
	_KamMainUiScript = load("res://scripts/ui/kam_main_ui.gd")
	_load_cover_protagonist_pref()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_shell()
	_refresh_auth_ui()
	if not skip_boot_home:
		_show_home()

func _build_shell() -> void:
	# Fallback parchment fill under illustration
	var bg := ColorRect.new()
	bg.color = Color(0.78, 0.76, 0.72)  # match calligraphy paper; avoid bright letterbox peek
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Full-bleed Style C corner-character illustration (金金/阿雞/樂天/阿隆哥)
	_bg_tex = TextureRect.new()
	_bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# 1280x800 full-bleed calligraphy (paper edge extended); scale fills viewport, no letterbox / no side crop
	_bg_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_tex.texture = _load_login_bg_texture()
	add_child(_bg_tex)

	_home_root = Control.new()
	_home_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_home_root)
	_build_home(_home_root)

	_duo_login_panel = _build_duo_login_overlay()
	_duo_login_panel.visible = false
	add_child(_duo_login_panel)

	_leaderboard_panel = _build_leaderboard_overlay()
	_leaderboard_panel.visible = false
	add_child(_leaderboard_panel)

	_settings_panel = _build_settings_overlay()
	_settings_panel.visible = false
	add_child(_settings_panel)

	_protagonist_panel = _build_protagonist_overlay()
	_protagonist_panel.visible = false
	add_child(_protagonist_panel)

	_setup_panel = _build_setup_overlay()
	_setup_panel.visible = false
	add_child(_setup_panel)

	_character_select_panel = _build_character_select_overlay()
	_character_select_panel.visible = false
	add_child(_character_select_panel)

	_mode_select_panel = _build_mode_select_overlay()
	_mode_select_panel.visible = false
	add_child(_mode_select_panel)

	_four_setup_panel = _build_four_setup_overlay()
	_four_setup_panel.visible = false
	add_child(_four_setup_panel)

	_four_cast_panel = _build_four_cast_overlay()
	_four_cast_panel.visible = false
	add_child(_four_cast_panel)

	_stack_setup_panel = _build_stack_setup_overlay()
	_stack_setup_panel.visible = false
	add_child(_stack_setup_panel)

	_kam_setup_panel = _build_kam_setup_overlay()
	_kam_setup_panel.visible = false
	add_child(_kam_setup_panel)

	_match_host = Control.new()
	_match_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_match_host.visible = false
	add_child(_match_host)

	_style_home_chrome()


func _load_login_bg_texture() -> Texture2D:
	## Prefer fresh Image.load so replaced art shows without waiting for editor reimport.
	## Primary: 選定封面主角三鍵圖. Fallback: 金金定稿 → calligraphy → Style C corners.
	var primary := str(COVER_PROTAGONIST_PATHS.get(_cover_protagonist_id, COVER_PROTAGONIST_PATHS[MangqiCornerCast.Id.JINJIN]))
	var candidates := [
		primary,
		"res://assets/ui/login_cover_protagonist_jinjin.jpg",
		"res://assets/ui/login_cover_zhiwang_c_mono_b_menu.jpg",
		"res://assets/ui/login_bg_hk_calligraphy.jpg",
		"res://assets/ui/login_bg_corners.png",
	]
	var seen: Dictionary = {}
	for bg_path in candidates:
		if seen.has(bg_path):
			continue
		seen[bg_path] = true
		var abs_path := ProjectSettings.globalize_path(bg_path)
		var img := Image.new()
		var err := img.load(abs_path)
		if err == OK:
			return ImageTexture.create_from_image(img)
		if ResourceLoader.exists(bg_path):
			var res: Resource = load(bg_path)
			if res is Texture2D:
				return res as Texture2D
		push_warning("login_bg load failed: %s err=%s" % [abs_path, err])
	return null


func _load_cover_protagonist_pref() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(COVER_SETTINGS_PATH)
	if err != OK:
		_cover_protagonist_id = MangqiCornerCast.DEFAULT_ID
		return
	var raw: int = int(cfg.get_value(COVER_SETTINGS_SECTION, COVER_PROTAGONIST_KEY, MangqiCornerCast.DEFAULT_ID))
	if MangqiCornerCast.is_valid_id(raw):
		_cover_protagonist_id = raw
	else:
		_cover_protagonist_id = MangqiCornerCast.DEFAULT_ID


func _save_cover_protagonist_pref() -> void:
	var cfg := ConfigFile.new()
	cfg.load(COVER_SETTINGS_PATH)  # keep other keys if any
	cfg.set_value(COVER_SETTINGS_SECTION, COVER_PROTAGONIST_KEY, _cover_protagonist_id)
	var err := cfg.save(COVER_SETTINGS_PATH)
	if err != OK:
		push_warning("cover protagonist save failed: %s err=%s" % [COVER_SETTINGS_PATH, err])


func _apply_cover_protagonist(id: int, persist: bool = true) -> void:
	if not MangqiCornerCast.is_valid_id(id):
		return
	_cover_protagonist_id = id
	if _bg_tex:
		_bg_tex.texture = _load_login_bg_texture()
	if persist:
		_save_cover_protagonist_pref()
	_refresh_protagonist_cards()


func _load_character_texture(id: int) -> Texture2D:
	var path := str(CHARACTER_ART_PATHS.get(id, ""))
	if path.is_empty():
		return null
	var img := Image.new()
	var err := img.load(ProjectSettings.globalize_path(path))
	if err == OK:
		return ImageTexture.create_from_image(_crop_character_plate(img))
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			return res as Texture2D
	push_warning("character art load failed: %s err=%s" % [path, err])
	return null


## Approved plates are wide with empty paper; crop to the ink so the card shows the bust.
func _crop_character_plate(img: Image) -> Image:
	if img == null or img.is_empty():
		return img
	var src: Image = img.duplicate()
	if src.get_format() != Image.FORMAT_RGBA8 and src.get_format() != Image.FORMAT_RGB8:
		src.convert(Image.FORMAT_RGBA8)
	var w: int = src.get_width()
	var h: int = src.get_height()
	var minx: int = w
	var miny: int = h
	var maxx: int = 0
	var maxy: int = 0
	var step: int = 3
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
	if maxx <= minx or maxy <= miny:
		return img
	var pad_x: int = int(float(w) * 0.03)
	var pad_y: int = int(float(h) * 0.04)
	minx = maxi(0, minx - pad_x)
	miny = maxi(0, miny - pad_y)
	maxx = mini(w - 1, maxx + pad_x)
	maxy = mini(h - 1, maxy + pad_y)
	var cropped: Image = src.get_region(Rect2i(minx, miny, maxx - minx + 1, maxy - miny + 1))
	return cropped if cropped != null else img


func _build_home(parent: Control) -> void:
	# 定稿封面：左下三鍵透明熱區（開始遊戲／排行榜／設定；勿擋「盲棋之王」／金金）
	_cover_menu = Control.new()
	_cover_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_cover_menu)
	var cover_handlers := [
		_on_cover_solo_game,  # 開始遊戲 → 原一人登入流程
		_on_open_leaderboard,
		_on_open_settings,
	]
	var cover_names := ["開始遊戲", "排行榜", "設定"]
	for i in COVER_HOTSPOTS.size():
		var hs: Array = COVER_HOTSPOTS[i]
		var hit := Button.new()
		hit.name = "CoverHot_%s" % cover_names[i]
		hit.focus_mode = Control.FOCUS_NONE
		hit.mouse_filter = Control.MOUSE_FILTER_STOP
		hit.flat = true
		hit.tooltip_text = cover_names[i]
		hit.set_anchor(SIDE_LEFT, float(hs[0]) / COVER_ART_W)
		hit.set_anchor(SIDE_TOP, float(hs[1]) / COVER_ART_H)
		hit.set_anchor(SIDE_RIGHT, float(hs[2]) / COVER_ART_W)
		hit.set_anchor(SIDE_BOTTOM, float(hs[3]) / COVER_ART_H)
		hit.offset_left = 0.0
		hit.offset_top = 0.0
		hit.offset_right = 0.0
		hit.offset_bottom = 0.0
		var empty := StyleBoxEmpty.new()
		hit.add_theme_stylebox_override("normal", empty)
		hit.add_theme_stylebox_override("pressed", empty)
		hit.add_theme_stylebox_override("hover", empty)
		hit.add_theme_stylebox_override("focus", empty)
		hit.add_theme_stylebox_override("disabled", empty)
		hit.pressed.connect(cover_handlers[i])
		_cover_menu.add_child(hit)

	# 一人登入：右側宣紙面板（預設隱藏；點「開始遊戲」才開）— 避開左上標題與左下三鍵
	_solo_login_wrap = Control.new()
	_solo_login_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_solo_login_wrap.visible = false
	parent.add_child(_solo_login_wrap)
	var dim_solo := ColorRect.new()
	dim_solo.color = Color(0.05, 0.04, 0.03, 0.28)
	dim_solo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_solo.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_hide_solo_login()
	)
	_solo_login_wrap.add_child(dim_solo)
	var bottom := MarginContainer.new()
	bottom.set_anchor(SIDE_LEFT, 0.52)
	bottom.set_anchor(SIDE_TOP, 0.28)
	bottom.set_anchor(SIDE_RIGHT, 0.94)
	bottom.set_anchor(SIDE_BOTTOM, 0.92)
	bottom.offset_left = 0.0
	bottom.offset_top = 0.0
	bottom.offset_right = 0.0
	bottom.offset_bottom = 0.0
	_solo_login_wrap.add_child(bottom)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	root.alignment = BoxContainer.ALIGNMENT_END
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom.add_child(root)

	# --- Xuan-paper / wood-ink account panel ---
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _login_paper_panel_style())
	root.add_child(panel)

	var panel_inner := VBoxContainer.new()
	panel_inner.add_theme_constant_override("separation", 6)
	panel_inner.custom_minimum_size = Vector2(400, 0)
	panel.add_child(panel_inner)

	# Guest auth form
	_auth_box = VBoxContainer.new()
	_auth_box.add_theme_constant_override("separation", 6)
	panel_inner.add_child(_auth_box)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_auth_box.add_child(mode_row)

	var mode_group := ButtonGroup.new()
	_btn_new = Button.new()
	_btn_new.text = "新玩家"
	_btn_new.set_meta("login_paper", true)
	_btn_new.custom_minimum_size = Vector2(0, 30)
	_btn_new.toggle_mode = true
	_btn_new.button_group = mode_group
	_btn_new.button_pressed = true
	_btn_new.pressed.connect(func() -> void: _set_mode(AuthMode.REGISTER))
	mode_row.add_child(_btn_new)

	_btn_existing = Button.new()
	_btn_existing.text = "玩家登入"
	_btn_existing.set_meta("login_paper", true)
	_btn_existing.custom_minimum_size = Vector2(0, 30)
	_btn_existing.toggle_mode = true
	_btn_existing.button_group = mode_group
	_btn_existing.pressed.connect(func() -> void: _set_mode(AuthMode.LOGIN))
	mode_row.add_child(_btn_existing)

	_user_edit = LineEdit.new()
	_user_edit.placeholder_text = "帳號"
	_user_edit.custom_minimum_size = Vector2(0, 34)
	_style_login_line_edit(_user_edit)
	_auth_box.add_child(_user_edit)

	_pass_edit = LineEdit.new()
	_pass_edit.placeholder_text = "密碼"
	_pass_edit.secret = true
	_pass_edit.custom_minimum_size = Vector2(0, 34)
	_style_login_line_edit(_pass_edit)
	_pass_edit.text_submitted.connect(func(_t: String) -> void: _on_confirm())
	_auth_box.add_child(_pass_edit)

	_confirm_btn = Button.new()
	_confirm_btn.text = "註冊並登入"
	_confirm_btn.set_meta("login_paper", true)
	_confirm_btn.set_meta("login_primary_ink", true)
	_confirm_btn.custom_minimum_size = Vector2(0, 36)
	_confirm_btn.pressed.connect(_on_confirm)
	_auth_box.add_child(_confirm_btn)

	_error_label = Label.new()
	_error_label.text = ""
	_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_label.add_theme_color_override("font_color", Color(0.72, 0.22, 0.18))
	_error_label.add_theme_font_size_override("font_size", 13)
	_error_label.visible = false
	_auth_box.add_child(_error_label)

	# Logged-in block
	_logged_box = VBoxContainer.new()
	_logged_box.add_theme_constant_override("separation", 5)
	_logged_box.visible = false
	panel_inner.add_child(_logged_box)

	_user_label = Label.new()
	_user_label.add_theme_font_size_override("font_size", 16)
	_user_label.add_theme_color_override("font_color", Color(0.18, 0.15, 0.12))
	_logged_box.add_child(_user_label)

	_rating_label = Label.new()
	_rating_label.add_theme_font_size_override("font_size", 22)
	_rating_label.add_theme_color_override("font_color", Color(0.45, 0.22, 0.14))
	_logged_box.add_child(_rating_label)

	_logout_btn = Button.new()
	_logout_btn.text = "登出"
	_logout_btn.set_meta("login_paper", true)
	_logout_btn.focus_mode = Control.FOCUS_ALL
	_logout_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_logout_btn.custom_minimum_size = Vector2(0, 40)
	_logout_btn.pressed.connect(_on_logout)
	_logged_box.add_child(_logout_btn)

	# --- 一人登入後動作（排行榜／設定改由封面三鍵）---
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(actions)

	var back_cover := Button.new()
	back_cover.text = "返回封面"
	back_cover.set_meta("login_paper", true)
	back_cover.custom_minimum_size = Vector2(110, 40)
	back_cover.pressed.connect(_hide_solo_login)
	actions.add_child(back_cover)

	_start_btn = Button.new()
	_start_btn.text = "開始"
	_start_btn.custom_minimum_size = Vector2(200, 48)
	_start_btn.pressed.connect(_on_start)
	actions.add_child(_start_btn)

	_need_login_hint = Label.new()
	_need_login_hint.text = ""
	_need_login_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_need_login_hint.add_theme_color_override("font_color", Color(0.72, 0.22, 0.18))
	_need_login_hint.add_theme_font_size_override("font_size", 13)
	_need_login_hint.visible = false
	root.add_child(_need_login_hint)




func _is_web_guest_mode() -> bool:
	## Web export: no forced login. force_web_guest lets editor/smoke exercise the same path.
	return OS.has_feature("web") or force_web_guest


func _apply_web_ui_gates() -> void:
	## Web／桌面統一開立體入口（測試版）；排行仍顯示本機持久提示。Call after toggling force_web_guest.
	## 任務 C：取消「即將推出／第一階段不開放」軟閘；公開重掛另點頭。
	if _mode_stack_btn:
		_mode_stack_btn.text = "立體盲棋（測試版）"
		_mode_stack_btn.disabled = false
		_mode_stack_btn.tooltip_text = ""
	if _lb_web_hint:
		_lb_web_hint.visible = _is_web_guest_mode()


func _open_mode_select_from_cover() -> void:
	## Shared: after login Start, or Web cover「開始遊戲」without login.
	_need_login_hint.text = ""
	_need_login_hint.visible = false
	_setup_error.text = ""
	_home_root.visible = false
	_match_host.visible = false
	_leaderboard_panel.visible = false
	_settings_panel.visible = false
	_setup_panel.visible = false
	_character_select_panel.visible = false
	if _four_setup_panel:
		_four_setup_panel.visible = false
	if _four_cast_panel:
		_four_cast_panel.visible = false
	if _stack_setup_panel:
		_stack_setup_panel.visible = false
	if _kam_setup_panel:
		_kam_setup_panel.visible = false
	_mode_select_panel.visible = true
	_mode_select_panel.move_to_front()


func _on_cover_solo_game() -> void:
	## 封面「開始遊戲」→ 桌面：一人登入；Web：直接選模式（無登入閘）
	if _duo_login_panel:
		_duo_login_panel.visible = false
	if _is_web_guest_mode():
		_pending_cover_flow = 0
		_hide_solo_login()
		_open_mode_select_from_cover()
		return
	_pending_cover_flow = 1
	_show_solo_login()


func _on_cover_duo_game() -> void:
	## 內部仍保留；封面已無二人熱區，勿從主選單呼叫
	_pending_cover_flow = 2
	_hide_solo_login()
	_show_duo_login()


func _show_solo_login() -> void:
	if _solo_login_wrap:
		_solo_login_wrap.visible = true
		_solo_login_wrap.move_to_front()
	_refresh_auth_ui()


func _hide_solo_login() -> void:
	if _solo_login_wrap:
		_solo_login_wrap.visible = false
	if _pending_cover_flow == 1:
		_pending_cover_flow = 0


func _show_duo_login() -> void:
	if _duo_login_panel == null:
		return
	_refresh_duo_login_ui()
	_duo_login_panel.visible = true
	_duo_login_panel.move_to_front()


func _hide_duo_login() -> void:
	if _duo_login_panel:
		_duo_login_panel.visible = false
	if _pending_cover_flow == 2:
		_pending_cover_flow = 0


func _refresh_duo_login_ui() -> void:
	if _duo_a_info == null:
		return
	if accounts != null and accounts.is_logged_in():
		_duo_a_info.text = "甲方已登入：%s" % str(accounts.current_player["username"])
		if _duo_logout_btn:
			_duo_logout_btn.visible = true
		if _duo_a_user:
			_duo_a_user.text = str(accounts.current_player["username"])
			_duo_a_user.editable = false
		if _duo_a_pass:
			_duo_a_pass.text = ""
			_duo_a_pass.editable = false
			_duo_a_pass.placeholder_text = "（已登入）"
	else:
		_duo_a_info.text = "甲方：請登入本機帳號"
		if _duo_logout_btn:
			_duo_logout_btn.visible = false
		if _duo_a_user:
			_duo_a_user.editable = true
		if _duo_a_pass:
			_duo_a_pass.editable = true
			_duo_a_pass.placeholder_text = "密碼"
	if _duo_error:
		_duo_error.text = ""
		_duo_error.visible = false


func _build_duo_login_overlay() -> Control:
	## 二人遊戲：甲方＋乙方雙登入（對齊經典 PvP 雙帳路徑）
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.04, 0.03, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_hide_duo_login()
	)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var shell := PanelContainer.new()
	shell.custom_minimum_size = Vector2(520, 420)
	shell.add_theme_stylebox_override("panel", _login_paper_panel_style())
	center.add_child(shell)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	shell.add_child(v)
	var hdr := Label.new()
	hdr.text = "二人遊戲 — 雙人登入"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", Color(0.28, 0.16, 0.10))
	v.add_child(hdr)
	var hint := Label.new()
	hint.text = "甲方／乙方須為本機不同帳號。登入後選角並進入經典對局設定（玩家 vs 玩家）。"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.35, 0.28, 0.22))
	v.add_child(hint)
	_duo_a_info = Label.new()
	_duo_a_info.add_theme_font_size_override("font_size", 14)
	_duo_a_info.add_theme_color_override("font_color", Color(0.45, 0.22, 0.14))
	v.add_child(_duo_a_info)
	_duo_logout_btn = Button.new()
	_duo_logout_btn.text = "登出甲方"
	_duo_logout_btn.set_meta("login_paper", true)
	_duo_logout_btn.custom_minimum_size = Vector2(0, 32)
	_duo_logout_btn.visible = false
	_duo_logout_btn.pressed.connect(_on_logout)
	v.add_child(_duo_logout_btn)
	_duo_a_user = LineEdit.new()
	_duo_a_user.placeholder_text = "甲方帳號"
	_duo_a_user.custom_minimum_size = Vector2(0, 34)
	_style_login_line_edit(_duo_a_user)
	v.add_child(_duo_a_user)
	_duo_a_pass = LineEdit.new()
	_duo_a_pass.placeholder_text = "甲方密碼"
	_duo_a_pass.secret = true
	_duo_a_pass.custom_minimum_size = Vector2(0, 34)
	_style_login_line_edit(_duo_a_pass)
	v.add_child(_duo_a_pass)
	var bhdr := Label.new()
	bhdr.text = "乙方"
	bhdr.add_theme_font_size_override("font_size", 14)
	bhdr.add_theme_color_override("font_color", Color(0.28, 0.16, 0.10))
	v.add_child(bhdr)
	_duo_b_user = LineEdit.new()
	_duo_b_user.placeholder_text = "乙方帳號"
	_duo_b_user.custom_minimum_size = Vector2(0, 34)
	_style_login_line_edit(_duo_b_user)
	v.add_child(_duo_b_user)
	_duo_b_pass = LineEdit.new()
	_duo_b_pass.placeholder_text = "乙方密碼"
	_duo_b_pass.secret = true
	_duo_b_pass.custom_minimum_size = Vector2(0, 34)
	_style_login_line_edit(_duo_b_pass)
	v.add_child(_duo_b_pass)
	_duo_error = Label.new()
	_duo_error.visible = false
	_duo_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_duo_error.add_theme_color_override("font_color", Color(0.72, 0.22, 0.18))
	_duo_error.add_theme_font_size_override("font_size", 13)
	v.add_child(_duo_error)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var back := Button.new()
	back.text = "返回封面"
	back.set_meta("login_paper", true)
	back.custom_minimum_size = Vector2(120, 40)
	back.pressed.connect(_hide_duo_login)
	row.add_child(back)
	var go := Button.new()
	go.text = "確認並選角"
	go.set_meta("login_paper", true)
	go.set_meta("login_primary_ink", true)
	go.custom_minimum_size = Vector2(160, 40)
	go.pressed.connect(_on_duo_login_confirm)
	row.add_child(go)
	return overlay


func _on_duo_login_confirm() -> void:
	if _busy:
		return
	var a_user := _duo_a_user.text.strip_edges() if _duo_a_user else ""
	var a_pass := _duo_a_pass.text if _duo_a_pass else ""
	var b_user := _duo_b_user.text.strip_edges() if _duo_b_user else ""
	var b_pass := _duo_b_pass.text if _duo_b_pass else ""
	if not accounts.is_logged_in():
		if a_user.is_empty() or a_pass.is_empty():
			_duo_error.text = "請輸入甲方帳號與密碼"
			_duo_error.visible = true
			return
		if not accounts.login(a_user, a_pass):
			_duo_error.text = "甲方帳號或密碼錯誤"
			_duo_error.visible = true
			return
	else:
		a_user = str(accounts.current_player["username"])
	if b_user.is_empty() or b_pass.is_empty():
		_duo_error.text = "請輸入乙方帳號與密碼"
		_duo_error.visible = true
		return
	if b_user.to_lower() == a_user.to_lower():
		_duo_error.text = "乙方不可與甲方相同"
		_duo_error.visible = true
		return
	if not accounts.try_verify_credentials(b_user, b_pass):
		_duo_error.text = "乙方帳號或密碼錯誤"
		_duo_error.visible = true
		return
	_setup_match_mode = 1
	if _setup_b_user:
		_setup_b_user.text = b_user
	if _setup_b_pass:
		_setup_b_pass.text = b_pass
	_duo_error.text = ""
	_duo_error.visible = false
	_hide_duo_login()
	_refresh_auth_ui()
	_pending_cover_flow = 0
	_home_root.visible = true
	_match_host.visible = false
	_leaderboard_panel.visible = false
	_settings_panel.visible = false
	_setup_panel.visible = false
	_mode_select_panel.visible = false
	if _four_setup_panel:
		_four_setup_panel.visible = false
	if _four_cast_panel:
		_four_cast_panel.visible = false
	if _character_select_panel:
		_character_select_panel.visible = true
		_character_select_panel.move_to_front()
		_refresh_character_select_ui()
	_set_setup_mode(1)


func _select_character(id: int) -> void:
	if not MangqiCornerCast.is_valid_id(id):
		id = MangqiCornerCast.DEFAULT_ID
	selected_character_id = id
	_refresh_character_select_ui()


func _refresh_character_select_ui() -> void:
	if _character_select_label != null:
		var e: Dictionary = MangqiCornerCast.entry(selected_character_id)
		_character_select_label.text = "已選：%s" % str(e["name"])
	for i in _character_select_cards.size():
		var card: PanelContainer = _character_select_cards[i]
		var cid: int = int(card.get_meta("cast_id", -1))
		card.add_theme_stylebox_override("panel", _character_card_style(cid == selected_character_id))


func _build_mode_select_overlay() -> Control:
	## First screen after successful login Start: classic / four.
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var shell := PanelContainer.new()
	shell.custom_minimum_size = Vector2(520, 500)
	shell.add_theme_stylebox_override("panel", MangqiArtTheme.panel_style(true))
	center.add_child(shell)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	shell.add_child(v)

	var title := Label.new()
	title.text = "選擇模式"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
	v.add_child(title)

	# 副標已刪：模式按鈕本身已可選
	var classic_btn := Button.new()
	classic_btn.text = "經典盲棋"
	classic_btn.custom_minimum_size = Vector2(0, 56)
	classic_btn.pressed.connect(_on_choose_classic_mode)
	v.add_child(classic_btn)

	var four_btn := Button.new()
	four_btn.text = "四人盲棋"
	four_btn.custom_minimum_size = Vector2(0, 56)
	four_btn.pressed.connect(_on_choose_four_mode)
	v.add_child(four_btn)

	_mode_stack_btn = Button.new()
	_mode_stack_btn.custom_minimum_size = Vector2(0, 56)
	_mode_stack_btn.pressed.connect(_on_choose_stack_mode)
	v.add_child(_mode_stack_btn)
	_apply_web_ui_gates()

	var kam_btn := Button.new()
	kam_btn.text = "冚棋（測試版）"
	kam_btn.custom_minimum_size = Vector2(0, 56)
	kam_btn.pressed.connect(_on_choose_kam_mode)
	v.add_child(kam_btn)

	var back := Button.new()
	back.text = "返回"
	back.custom_minimum_size = Vector2(0, 40)
	back.pressed.connect(func() -> void:
		overlay.visible = false
		_show_home()
	)
	v.add_child(back)
	return overlay


func _on_choose_classic_mode() -> void:
	if _mode_select_panel:
		_mode_select_panel.visible = false
	_refresh_setup_diff_options()
	_set_setup_mode(_setup_match_mode)
	_setup_b_pass.text = ""
	_character_select_panel.visible = true
	_character_select_panel.move_to_front()
	_refresh_character_select_ui()


func _on_choose_four_mode() -> void:
	if _mode_select_panel:
		_mode_select_panel.visible = false
	_four_setup_error.text = ""
	_four_setup_b_pass.text = ""
	_refresh_four_diff_options()
	_set_four_setup_mode(_four_setup_match_mode)
	_four_setup_panel.visible = true
	_four_setup_panel.move_to_front()



func _on_choose_stack_mode() -> void:
	## Web／訪客亦可進立體設定（任務 C）；不再軟閘 return。
	if _mode_select_panel:
		_mode_select_panel.visible = false
	_set_stack_setup_mode(_stack_setup_match_mode)
	_stack_setup_panel.visible = true
	_stack_setup_panel.move_to_front()


func _build_stack_setup_overlay() -> Control:
	## Stereo/stack test: PvAI or hotseat. Corner cast from home selection; Elo optional.
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", MangqiArtTheme.panel_style(true))
	card.custom_minimum_size = Vector2(540, 520)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var hdr := Label.new()
	hdr.text = "立體盲棋（對局設定）"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 24)
	hdr.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
	v.add_child(hdr)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(mode_row)

	var mode_group := ButtonGroup.new()
	_stack_setup_mode_pvai = Button.new()
	_stack_setup_mode_pvai.text = "玩家 vs AI"
	_stack_setup_mode_pvai.toggle_mode = true
	_stack_setup_mode_pvai.button_group = mode_group
	_stack_setup_mode_pvai.button_pressed = true
	_stack_setup_mode_pvai.pressed.connect(func() -> void: _set_stack_setup_mode(0))
	mode_row.add_child(_stack_setup_mode_pvai)

	_stack_setup_mode_hotseat = Button.new()
	_stack_setup_mode_hotseat.text = "玩家vs玩家"
	_stack_setup_mode_hotseat.toggle_mode = true
	_stack_setup_mode_hotseat.button_group = mode_group
	_stack_setup_mode_hotseat.pressed.connect(func() -> void: _set_stack_setup_mode(1))
	mode_row.add_child(_stack_setup_mode_hotseat)

	var hint := Label.new()
	hint.text = "4×4 雙層堆疊盲棋。只動各格頂層；同層可踏／爬（踏敵須己階≥敵，踏己不限）。階級為將＞車＞馬＞炮＞士＞象＞卒；大可吃小、同級互吃；卒可吃將、將不可吃卒；炮與其他子同一套階級吃法。可移、吃、垂空吃；選定後經選擇格確認。無子或無合法著即負。"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	hint.add_theme_font_size_override("font_size", 13)
	v.add_child(hint)

	_stack_setup_b_box = VBoxContainer.new()
	_stack_setup_b_box.add_theme_constant_override("separation", 8)
	_stack_setup_b_box.visible = false
	v.add_child(_stack_setup_b_box)
	var ahdr := Label.new()
	ahdr.text = "甲方（目前登入）"
	ahdr.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	_stack_setup_b_box.add_child(ahdr)
	_stack_setup_a_info = Label.new()
	_stack_setup_a_info.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	_stack_setup_a_info.add_theme_font_size_override("font_size", 13)
	_stack_setup_b_box.add_child(_stack_setup_a_info)
	var bhdr := Label.new()
	bhdr.text = "乙方／玩家2 登入（須本機既有帳號）"
	bhdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bhdr.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	_stack_setup_b_box.add_child(bhdr)
	_stack_setup_b_user = LineEdit.new()
	_stack_setup_b_user.placeholder_text = "乙方帳號"
	_stack_setup_b_user.custom_minimum_size = Vector2(0, 36)
	_stack_setup_b_box.add_child(_stack_setup_b_user)
	_stack_setup_b_pass = LineEdit.new()
	_stack_setup_b_pass.placeholder_text = "乙方密碼"
	_stack_setup_b_pass.secret = true
	_stack_setup_b_pass.custom_minimum_size = Vector2(0, 36)
	_stack_setup_b_box.add_child(_stack_setup_b_pass)

	_stack_setup_error = Label.new()
	_stack_setup_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack_setup_error.add_theme_color_override("font_color", MangqiArtTheme.WARN)
	v.add_child(_stack_setup_error)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(actions)
	var start_btn := Button.new()
	start_btn.text = "開始對局"
	start_btn.custom_minimum_size = Vector2(120, 40)
	start_btn.pressed.connect(_on_stack_setup_start)
	actions.add_child(start_btn)
	var back := Button.new()
	back.text = "返回"
	back.custom_minimum_size = Vector2(100, 40)
	back.pressed.connect(func() -> void:
		_stack_setup_panel.visible = false
		_mode_select_panel.visible = true
	)
	actions.add_child(back)
	return overlay


func _set_stack_setup_mode(mode: int) -> void:
	_stack_setup_match_mode = mode
	if _stack_setup_mode_pvai:
		_stack_setup_mode_pvai.button_pressed = (mode == 0)
	if _stack_setup_mode_hotseat:
		_stack_setup_mode_hotseat.button_pressed = (mode == 1)
	if _stack_setup_b_box:
		_stack_setup_b_box.visible = (mode == 1)
	if mode == 1:
		_refresh_pvp_a_info(_stack_setup_a_info)
	if _stack_setup_error:
		_stack_setup_error.text = ""


func _on_stack_setup_start() -> void:
	## 對齊經典／冚棋：Web 訪客可不登入開 PvAI；同機熱座可空白乙方＝訪客B。
	if not accounts.is_logged_in() and not _is_web_guest_mode():
		if _stack_setup_error:
			_stack_setup_error.text = "請先登入"
		return
	var match_mode := MangqiStackSession.Mode.PVAI
	var player_b := ""
	if _stack_setup_match_mode == 1:
		match_mode = MangqiStackSession.Mode.HOTSEAT
		var b_user := _stack_setup_b_user.text.strip_edges() if _stack_setup_b_user else ""
		var b_pass := _stack_setup_b_pass.text if _stack_setup_b_pass else ""
		if _is_web_guest_mode() and not accounts.is_logged_in():
			if b_user.is_empty():
				b_user = "訪客B"
			player_b = b_user
		else:
			if b_user.is_empty() or b_pass.is_empty():
				_stack_setup_error.text = "請輸入乙方帳號與密碼"
				return
			var a_user := str(accounts.current_player["username"])
			if b_user.to_lower() == a_user.to_lower():
				_stack_setup_error.text = "乙方不可與自己相同"
				return
			if not accounts.try_verify_credentials(b_user, b_pass):
				_stack_setup_error.text = "乙方帳號或密碼錯誤"
				return
			if accounts.try_get_rating(b_user) == null:
				_stack_setup_error.text = "乙方帳號或密碼錯誤"
				return
			player_b = b_user
	_stack_setup_panel.visible = false
	_open_stack_match(match_mode, player_b)


func _open_stack_match(match_mode: MangqiStackSession.Mode, player_b: String = "", stack_diff: int = -1) -> void:
	_leaderboard_panel.visible = false
	_settings_panel.visible = false
	if _setup_panel:
		_setup_panel.visible = false
	if _character_select_panel:
		_character_select_panel.visible = false
	if _mode_select_panel:
		_mode_select_panel.visible = false
	if _four_setup_panel:
		_four_setup_panel.visible = false
	if _four_cast_panel:
		_four_cast_panel.visible = false
	if _stack_setup_panel:
		_stack_setup_panel.visible = false
	if _kam_setup_panel:
		_kam_setup_panel.visible = false
	_home_root.visible = false
	_match_host.visible = true
	if _match_ui != null:
		_match_ui.visible = false
	if _four_match_ui != null:
		_four_match_ui.visible = false
	if _kam_match_ui != null:
		_kam_match_ui.visible = false
	if _stack_match_ui == null:
		_stack_match_ui = _StackMainUiScript.new()
		_stack_match_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_match_host.add_child(_stack_match_ui)
		if _stack_match_ui.has_signal("match_settled"):
			_stack_match_ui.match_settled.connect(_on_match_settled)
		# 3D 載入失敗「回主畫面」／對局 request_home
		if _stack_match_ui.has_signal("request_home"):
			_stack_match_ui.request_home.connect(func() -> void:
				_on_match_request_home(_stack_match_ui)
			)
		# 離開只走選項→返回（既有 RETURN_CONFIRM）。不再注入「回主頁」。
	else:
		_stack_match_ui.visible = true
	if _stack_match_ui.has_method("configure_accounts"):
		_stack_match_ui.configure_accounts(accounts, player_b)
	if _stack_match_ui.has_method("configure_character"):
		_stack_match_ui.configure_character(selected_character_id, selected_character_b_id)
	if _stack_match_ui.has_method("start_configured_match"):
		_stack_match_ui.start_configured_match(match_mode, player_b, stack_diff)


func _inject_stack_back_button() -> void:
	# 規格 F：不再注入對手頭像頂上的回主頁。離開只走選項→返回。
	return


func _build_four_setup_overlay() -> Control:
	## Four-mode setup: PvAI / same-machine PvP, difficulty for PvAI only. No character/skills.
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", MangqiArtTheme.panel_style(true))
	card.custom_minimum_size = Vector2(560, 700)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	var hdr := Label.new()
	hdr.text = "四人盲棋（對局設定）"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 24)
	hdr.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
	v.add_child(hdr)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(mode_row)

	var mode_group := ButtonGroup.new()
	_four_setup_mode_pvai = Button.new()
	_four_setup_mode_pvai.text = "玩家 vs AI"
	_four_setup_mode_pvai.toggle_mode = true
	_four_setup_mode_pvai.button_group = mode_group
	_four_setup_mode_pvai.button_pressed = true
	_four_setup_mode_pvai.pressed.connect(func() -> void: _set_four_setup_mode(0))
	mode_row.add_child(_four_setup_mode_pvai)

	_four_setup_mode_pvp = Button.new()
	_four_setup_mode_pvp.text = "玩家 vs 玩家"
	_four_setup_mode_pvp.toggle_mode = true
	_four_setup_mode_pvp.button_group = mode_group
	_four_setup_mode_pvp.pressed.connect(func() -> void: _set_four_setup_mode(1))
	mode_row.add_child(_four_setup_mode_pvp)

	_four_setup_diff_row = HBoxContainer.new()
	_four_setup_diff_row.add_theme_constant_override("separation", 8)
	v.add_child(_four_setup_diff_row)
	var dl := Label.new()
	dl.text = "難度："
	dl.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	_four_setup_diff_row.add_child(dl)
	_four_setup_diff = OptionButton.new()
	_four_setup_diff_row.add_child(_four_setup_diff)
	_refresh_four_diff_options()

	var hint := Label.new()
	hint.text = "四人各執一色，半盤對陣。翻子定己方色後，走吃同經典：將＞車＞馬＞炮＞士＞象＞卒；大可吃小、同級互吃；卒可吃將、將不可吃卒；炮與其他子同一套階級吃法。注意半盤河界與可用範圍；清掉己方半盤對手後可越河，過楚河漢界進另半盤。吃光對手或對手無子可動為勝。登入後四角角色可投技能。"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	hint.add_theme_font_size_override("font_size", 13)
	v.add_child(hint)

	_four_setup_b_box = VBoxContainer.new()
	_four_setup_b_box.add_theme_constant_override("separation", 6)
	_four_setup_b_box.visible = true
	v.add_child(_four_setup_b_box)
	var ahdr := Label.new()
	ahdr.text = "席1 玩家左半（甲方／目前登入）"
	ahdr.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	_four_setup_b_box.add_child(ahdr)
	_four_setup_a_info = Label.new()
	_four_setup_a_info.text = ""
	_four_setup_a_info.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	_four_setup_a_info.add_theme_font_size_override("font_size", 13)
	_four_setup_b_box.add_child(_four_setup_a_info)
	var seat_hint := Label.new()
	seat_hint.text = "可再登入 1–3 名真實玩家（不同帳號）。空白席＝AI（角色隨機）。四人皆登入＝全熱座、無 AI。"
	seat_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	seat_hint.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	seat_hint.add_theme_font_size_override("font_size", 12)
	_four_setup_b_box.add_child(seat_hint)
	var bhdr := Label.new()
	bhdr.text = "席2 對手左半（可空＝AI）"
	bhdr.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	_four_setup_b_box.add_child(bhdr)
	_four_setup_b_user = LineEdit.new()
	_four_setup_b_user.placeholder_text = "帳號（可空）"
	_four_setup_b_user.custom_minimum_size = Vector2(0, 32)
	_four_setup_b_box.add_child(_four_setup_b_user)
	_four_setup_b_pass = LineEdit.new()
	_four_setup_b_pass.placeholder_text = "密碼（有帳號時必填）"
	_four_setup_b_pass.secret = true
	_four_setup_b_pass.custom_minimum_size = Vector2(0, 32)
	_four_setup_b_box.add_child(_four_setup_b_pass)
	var chdr := Label.new()
	chdr.text = "席3 玩家右半（可空＝同隊兼控／非第二帳號）"
	chdr.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	_four_setup_b_box.add_child(chdr)
	_four_setup_seat2_user = LineEdit.new()
	_four_setup_seat2_user.placeholder_text = "帳號（可空）"
	_four_setup_seat2_user.custom_minimum_size = Vector2(0, 32)
	_four_setup_b_box.add_child(_four_setup_seat2_user)
	_four_setup_seat2_pass = LineEdit.new()
	_four_setup_seat2_pass.placeholder_text = "密碼（有帳號時必填）"
	_four_setup_seat2_pass.secret = true
	_four_setup_seat2_pass.custom_minimum_size = Vector2(0, 32)
	_four_setup_b_box.add_child(_four_setup_seat2_pass)
	var dhdr := Label.new()
	dhdr.text = "席4 對手右半（可空＝AI 或同隊兼控）"
	dhdr.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	_four_setup_b_box.add_child(dhdr)
	_four_setup_seat3_user = LineEdit.new()
	_four_setup_seat3_user.placeholder_text = "帳號（可空）"
	_four_setup_seat3_user.custom_minimum_size = Vector2(0, 32)
	_four_setup_b_box.add_child(_four_setup_seat3_user)
	_four_setup_seat3_pass = LineEdit.new()
	_four_setup_seat3_pass.placeholder_text = "密碼（有帳號時必填）"
	_four_setup_seat3_pass.secret = true
	_four_setup_seat3_pass.custom_minimum_size = Vector2(0, 32)
	_four_setup_b_box.add_child(_four_setup_seat3_pass)

	_four_setup_error = Label.new()
	_four_setup_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_four_setup_error.add_theme_color_override("font_color", MangqiArtTheme.WARN)
	v.add_child(_four_setup_error)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(actions)
	var start_btn := Button.new()
	start_btn.text = "開始對局"
	start_btn.custom_minimum_size = Vector2(120, 40)
	start_btn.pressed.connect(_on_four_setup_start)
	actions.add_child(start_btn)
	var back := Button.new()
	back.text = "返回"
	back.custom_minimum_size = Vector2(100, 40)
	back.pressed.connect(func() -> void:
		_four_setup_panel.visible = false
		_mode_select_panel.visible = true
	)
	actions.add_child(back)
	return overlay


func _set_four_setup_mode(mode: int) -> void:
	_four_setup_match_mode = mode
	_four_setup_error.text = ""
	_four_setup_mode_pvai.button_pressed = (mode == 0)
	_four_setup_mode_pvp.button_pressed = (mode == 1)
	# Difficulty always available (AI may fill empty seats).
	_four_setup_diff_row.visible = true
	_four_setup_b_box.visible = true
	_refresh_pvp_a_info(_four_setup_a_info)
	if mode == 0:
		# Quick solo: clear optional seats.
		if _four_setup_b_user: _four_setup_b_user.text = ""
		if _four_setup_b_pass: _four_setup_b_pass.text = ""
		if _four_setup_seat2_user: _four_setup_seat2_user.text = ""
		if _four_setup_seat2_pass: _four_setup_seat2_pass.text = ""
		if _four_setup_seat3_user: _four_setup_seat3_user.text = ""
		if _four_setup_seat3_pass: _four_setup_seat3_pass.text = ""


func _verify_optional_seat(user_edit: LineEdit, pass_edit: LineEdit, used: Dictionary) -> Variant:
	## Returns username String, "" if empty seat, or null on error (sets _four_setup_error).
	var u := user_edit.text.strip_edges() if user_edit else ""
	var pw := pass_edit.text if pass_edit else ""
	if u.is_empty():
		return ""
	if pw.is_empty():
		_four_setup_error.text = "席位 %s 請輸入密碼" % u
		return null
	var key := u.to_lower()
	if used.has(key):
		_four_setup_error.text = "帳號不可重複：%s" % u
		return null
	if not accounts.try_verify_credentials(u, pw):
		_four_setup_error.text = "帳號或密碼錯誤：%s" % u
		return null
	used[key] = true
	return u

func _on_four_setup_start() -> void:
	if not accounts.is_logged_in() and not _is_web_guest_mode():
		_four_setup_error.text = "請先登入"
		return
	var level: MangqiFourMatchSession.AiLevel = MangqiFourMatchSession.AiLevel.MID
	# id 對齊 enum：0GPT 1Grok 2Sai（無 Gemini／隱藏／豆包）
	var diff_id: int = _four_setup_diff.get_selected_id() if _four_setup_diff.item_count > 0 else 1
	match diff_id:
		0:
			level = MangqiFourMatchSession.AiLevel.EASY
		1:
			level = MangqiFourMatchSession.AiLevel.MID
		2:
			level = MangqiFourMatchSession.AiLevel.HARD
		5:
			# 舊 Gemini → Grok
			level = MangqiFourMatchSession.AiLevel.MID
		_:
			level = MangqiFourMatchSession.AiLevel.MID
	# Web 訪客：席1 空字串 → session 以「你」顯示、不計 Elo（human_seat_count==0 時 PVAI 仍可操控己方半盤）
	var a_user := str(accounts.current_player["username"]) if accounts.is_logged_in() else ""
	var used := {}
	if a_user != "":
		used[a_user.to_lower()] = true
	var s1 = _verify_optional_seat(_four_setup_b_user, _four_setup_b_pass, used)
	if s1 == null:
		return
	var s2 = _verify_optional_seat(_four_setup_seat2_user, _four_setup_seat2_pass, used)
	if s2 == null:
		return
	var s3 = _verify_optional_seat(_four_setup_seat3_user, _four_setup_seat3_pass, used)
	if s3 == null:
		return
	var seats: Array = [a_user, str(s1), str(s2), str(s3)]
	# Derive mode: any human on opp seats → PVP-like; else PVAI.
	var match_mode := MangqiFourMatchSession.Mode.PVAI
	if str(seats[1]) != "" or str(seats[3]) != "":
		match_mode = MangqiFourMatchSession.Mode.PVP
	elif _four_setup_match_mode == 1:
		# Explicit 玩家vs玩家 but no opp login → require at least 席2.
		_four_setup_error.text = "玩家vs玩家請至少登入席2（對手左半），或改選玩家vs AI"
		return
	_four_setup_panel.visible = false
	_begin_four_cast(level, match_mode, seats)


func _open_four_match(
	level: MangqiFourMatchSession.AiLevel,
	match_mode: MangqiFourMatchSession.Mode,
	player_b_or_seats = "",
	cast_ids: Array = [],
	empty_seats_are_ai: bool = false
) -> void:
	_leaderboard_panel.visible = false
	_settings_panel.visible = false
	if _setup_panel:
		_setup_panel.visible = false
	if _character_select_panel:
		_character_select_panel.visible = false
	if _mode_select_panel:
		_mode_select_panel.visible = false
	if _four_setup_panel:
		_four_setup_panel.visible = false
	if _four_cast_panel:
		_four_cast_panel.visible = false
	_home_root.visible = false
	_match_host.visible = true
	if _stack_match_ui != null:
		_stack_match_ui.visible = false
	if _kam_match_ui != null:
		_kam_match_ui.visible = false
	if _kam_setup_panel:
		_kam_setup_panel.visible = false
	# Hide classic match UI if present so four UI is alone.
	if _match_ui != null:
		_match_ui.visible = false
	if _four_match_ui == null:
		_four_match_ui = _FourMainUiScript.new()
		_four_match_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_match_host.add_child(_four_match_ui)
		if _four_match_ui.has_signal("match_settled"):
			_four_match_ui.match_settled.connect(_on_match_settled)
		call_deferred("_inject_four_back_button")
	else:
		_four_match_ui.visible = true
	var seats: Array = _four_cast_seats.duplicate() if _four_cast_seats.size() == 4 else ["", "", "", ""]
	var player_b := ""
	if typeof(player_b_or_seats) == TYPE_ARRAY and player_b_or_seats.size() == 4:
		seats = player_b_or_seats.duplicate()
	elif typeof(player_b_or_seats) == TYPE_STRING and str(player_b_or_seats) != "":
		player_b = str(player_b_or_seats)
		if seats[0] == "" and accounts.is_logged_in():
			seats[0] = str(accounts.current_player["username"])
		seats[1] = player_b
	if player_b == "" and seats.size() == 4:
		for i in [1, 2, 3]:
			if str(seats[i]).strip_edges() != "":
				player_b = str(seats[i])
				break
	if _four_match_ui.has_method("configure_accounts"):
		_four_match_ui.configure_accounts(accounts, player_b)
	if _four_match_ui.has_method("configure_empty_seats_are_ai"):
		_four_match_ui.configure_empty_seats_are_ai(empty_seats_are_ai)
	if _four_match_ui.has_method("configure_seats"):
		_four_match_ui.configure_seats(seats)
	if _four_match_ui.has_signal("request_home") and not _four_match_ui.has_meta("home_signal_connected"):
		_four_match_ui.set_meta("home_signal_connected", true)
		_four_match_ui.request_home.connect(func() -> void:
			_on_match_request_home(_four_match_ui)
		)
	if _four_match_ui.has_method("start_configured_match"):
		_four_match_ui.start_configured_match(level, match_mode, player_b, cast_ids)


func _inject_four_back_button() -> void:
	# 2026-11-20: four HUD now has 選項→返回 like classic. Do not inject 回主頁 over the right busts.
	return
	if _four_match_ui == null:
		return
	if _four_match_ui.has_meta("home_back_injected"):
		return
	_four_match_ui.set_meta("home_back_injected", true)
	var back := Button.new()
	back.text = "回主頁"
	back.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	back.offset_left = -110
	back.offset_top = 8
	back.offset_right = -16
	back.offset_bottom = 40
	back.pressed.connect(func() -> void:
		if _four_match_ui:
			_four_match_ui.visible = false
		_show_home()
	)
	_four_match_ui.add_child(back)
	MangqiArtTheme.apply_outline_button(back, false)


func _build_character_select_overlay() -> Control:
	## Dedicated post-login character screen. Login remains unchanged; this is the
	## first screen after pressing 開始 and before match setup.
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.30)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var shell := PanelContainer.new()
	shell.custom_minimum_size = Vector2(790, 548)
	shell.add_theme_stylebox_override("panel", MangqiArtTheme.panel_style(true))
	center.add_child(shell)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	shell.add_child(v)

	var title := Label.new()
	title.text = "選擇你的投能"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
	v.add_child(title)

	var sub := Label.new()
	sub.text = "每局開始前選一位角色；技能只在本局生效"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	v.add_child(sub)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(grid)

	_character_select_cards.clear()
	for e in MangqiCornerCast.catalog():
		var cid: int = int(e["id"])
		var wrap := Control.new()
		wrap.custom_minimum_size = Vector2(365, 168)
		grid.add_child(wrap)

		var card := PanelContainer.new()
		card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.add_theme_stylebox_override("panel", _character_card_style(cid == selected_character_id))
		card.set_meta("cast_id", cid)
		wrap.add_child(card)
		_character_select_cards.append(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		var portrait := TextureRect.new()
		portrait.custom_minimum_size = Vector2(156, 148)
		portrait.texture = _load_character_texture(cid)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(portrait)

		var copy := VBoxContainer.new()
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		copy.add_theme_constant_override("separation", 4)
		row.add_child(copy)
		var name_label := Label.new()
		name_label.text = str(e["name"])
		name_label.add_theme_font_size_override("font_size", 28)
		name_label.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
		copy.add_child(name_label)
		var desc := Label.new()
		desc.text = str(e["desc"])
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc.add_theme_font_size_override("font_size", 14)
		desc.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
		copy.add_child(desc)

		var skill := Label.new()
		skill.text = "特殊技能：%s" % str(e["skill_label"])
		skill.add_theme_font_size_override("font_size", 14)
		skill.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
		skill.size_flags_vertical = Control.SIZE_SHRINK_END
		copy.add_child(skill)

		var hit := Button.new()
		hit.flat = true
		hit.set_meta("character_hit", true)
		hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var clear := StyleBoxFlat.new()
		clear.bg_color = Color(0, 0, 0, 0)
		hit.add_theme_stylebox_override("normal", clear)
		hit.add_theme_stylebox_override("pressed", clear)
		hit.add_theme_stylebox_override("focus", clear)
		var hover := StyleBoxFlat.new()
		hover.bg_color = Color(MangqiArtTheme.ACCENT.r, MangqiArtTheme.ACCENT.g, MangqiArtTheme.ACCENT.b, 0.06)
		hover.border_width_left = 1
		hover.border_width_right = 1
		hover.border_width_top = 1
		hover.border_width_bottom = 1
		hover.border_color = MangqiArtTheme.ACCENT_DIM
		hover.corner_radius_top_left = 10
		hover.corner_radius_top_right = 10
		hover.corner_radius_bottom_left = 10
		hover.corner_radius_bottom_right = 10
		hit.add_theme_stylebox_override("hover", hover)
		hit.pressed.connect(func() -> void: _select_character(cid))
		wrap.add_child(hit)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(footer)
	_character_select_label = Label.new()
	_character_select_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_character_select_label.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
	_character_select_label.add_theme_font_size_override("font_size", 14)
	footer.add_child(_character_select_label)

	var back := Button.new()
	back.text = "返回"
	back.custom_minimum_size = Vector2(92, 40)
	back.pressed.connect(func() -> void:
		overlay.visible = false
		if _mode_select_panel:
			_mode_select_panel.visible = true
		else:
			_show_home()
	)
	footer.add_child(back)
	_character_select_button = Button.new()
	_character_select_button.text = "下一步：對局設定"
	_character_select_button.custom_minimum_size = Vector2(170, 40)
	_character_select_button.pressed.connect(func() -> void:
		overlay.visible = false
		_refresh_setup_diff_options()
		_refresh_b_character_picker()
		_set_setup_mode(_setup_match_mode)
		_setup_panel.visible = true
	)
	footer.add_child(_character_select_button)
	_refresh_character_select_ui()
	return overlay


func _character_card_style(selected: bool) -> StyleBoxFlat:
	var st := MangqiArtTheme.panel_style(false)
	st.bg_color = Color("#292930") if selected else Color("#1C1C20")
	st.border_color = MangqiArtTheme.ACCENT if selected else Color(1, 1, 1, 0.10)
	st.border_width_left = 2 if selected else 1
	st.border_width_right = 2 if selected else 1
	st.border_width_top = 2 if selected else 1
	st.border_width_bottom = 2 if selected else 1
	st.corner_radius_top_left = 10
	st.corner_radius_top_right = 10
	st.corner_radius_bottom_left = 10
	st.corner_radius_bottom_right = 10
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	return st


func _build_leaderboard_overlay() -> Control:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := PanelContainer.new()
	var st: StyleBoxFlat = MangqiArtTheme.panel_style(true)
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size = Vector2(420, 360)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var hdr := Label.new()
	hdr.text = "排行榜"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 24)
	hdr.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
	v.add_child(hdr)

	var cols := Label.new()
	cols.text = "名次｜帳號"
	cols.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	v.add_child(cols)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 220)
	v.add_child(scroll)

	_lb_list = VBoxContainer.new()
	_lb_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lb_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_lb_list)

	_lb_empty = Label.new()
	_lb_empty.text = "尚無玩家"
	_lb_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lb_empty.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	v.add_child(_lb_empty)

	_lb_web_hint = Label.new()
	_lb_web_hint.text = "本機瀏覽器儲存；清除網站資料後排名會消失。訪客可看不上榜。"
	_lb_web_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lb_web_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lb_web_hint.add_theme_font_size_override("font_size", 12)
	_lb_web_hint.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	_lb_web_hint.visible = false
	v.add_child(_lb_web_hint)

	var back := Button.new()
	back.text = "返回"
	back.pressed.connect(func() -> void:
		_leaderboard_panel.visible = false
		_show_home()
	)
	v.add_child(back)
	return overlay

func _build_settings_overlay() -> Control:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := PanelContainer.new()
	var st: StyleBoxFlat = MangqiArtTheme.panel_style(true)
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size = Vector2(340, 240)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var hdr := Label.new()
	hdr.text = "設定"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 22)
	hdr.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	v.add_child(hdr)

	var change_protag := Button.new()
	change_protag.text = "變更主角"
	change_protag.custom_minimum_size = Vector2(0, 40)
	change_protag.pressed.connect(_on_open_protagonist_picker)
	v.add_child(change_protag)

	var logout := Button.new()
	logout.text = "登出"
	logout.pressed.connect(func() -> void:
		_on_logout()
		_settings_panel.visible = false
		if _protagonist_panel:
			_protagonist_panel.visible = false
		_show_home()
	)
	v.add_child(logout)

	var back := Button.new()
	back.text = "返回"
	back.pressed.connect(func() -> void:
		_settings_panel.visible = false
		if _protagonist_panel:
			_protagonist_panel.visible = false
		_show_home()
	)
	v.add_child(back)
	return overlay


func _on_open_protagonist_picker() -> void:
	_settings_panel.visible = false
	if _protagonist_panel == null:
		return
	_refresh_protagonist_cards()
	_protagonist_panel.visible = true
	_protagonist_panel.move_to_front()


func _build_protagonist_overlay() -> Control:
	## 設定→變更主角：四角封面圖可選；套用後主封面 TextureRect 即換，三鍵熱區不變。
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := PanelContainer.new()
	var st: StyleBoxFlat = MangqiArtTheme.panel_style(true)
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size = Vector2(720, 520)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var hdr := Label.new()
	hdr.text = "變更主角"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 24)
	hdr.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
	v.add_child(hdr)

	var sub := Label.new()
	sub.text = "選擇封面主角；三鍵位置不變"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	v.add_child(sub)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(grid)

	_protagonist_cards.clear()
	for e in MangqiCornerCast.catalog():
		var cid: int = int(e["id"])
		var wrap := Control.new()
		wrap.custom_minimum_size = Vector2(330, 168)
		grid.add_child(wrap)

		var pcard := PanelContainer.new()
		pcard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pcard.add_theme_stylebox_override("panel", _character_card_style(cid == _cover_protagonist_id))
		pcard.set_meta("cast_id", cid)
		wrap.add_child(pcard)
		_protagonist_cards.append(pcard)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		pcard.add_child(row)

		var thumb := TextureRect.new()
		thumb.custom_minimum_size = Vector2(150, 148)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cover_path := str(COVER_PROTAGONIST_PATHS.get(cid, ""))
		if not cover_path.is_empty():
			var img := Image.new()
			if img.load(ProjectSettings.globalize_path(cover_path)) == OK:
				thumb.texture = ImageTexture.create_from_image(img)
		row.add_child(thumb)

		var copy := VBoxContainer.new()
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		copy.add_theme_constant_override("separation", 6)
		row.add_child(copy)
		var name_label := Label.new()
		name_label.text = str(e["name"])
		name_label.add_theme_font_size_override("font_size", 26)
		name_label.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
		copy.add_child(name_label)
		var hint := Label.new()
		hint.text = "套用為主封面"
		hint.add_theme_font_size_override("font_size", 13)
		hint.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
		copy.add_child(hint)

		var hit := Button.new()
		hit.flat = true
		hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var clear := StyleBoxFlat.new()
		clear.bg_color = Color(0, 0, 0, 0)
		hit.add_theme_stylebox_override("normal", clear)
		hit.add_theme_stylebox_override("pressed", clear)
		hit.add_theme_stylebox_override("focus", clear)
		var hover := StyleBoxFlat.new()
		hover.bg_color = Color(MangqiArtTheme.ACCENT.r, MangqiArtTheme.ACCENT.g, MangqiArtTheme.ACCENT.b, 0.06)
		hover.border_width_left = 1
		hover.border_width_right = 1
		hover.border_width_top = 1
		hover.border_width_bottom = 1
		hover.border_color = MangqiArtTheme.ACCENT_DIM
		hover.corner_radius_top_left = 10
		hover.corner_radius_top_right = 10
		hover.corner_radius_bottom_left = 10
		hover.corner_radius_bottom_right = 10
		hit.add_theme_stylebox_override("hover", hover)
		hit.pressed.connect(func() -> void: _on_pick_cover_protagonist(cid))
		wrap.add_child(hit)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(footer)
	_protagonist_label = Label.new()
	_protagonist_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_protagonist_label.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
	_protagonist_label.add_theme_font_size_override("font_size", 14)
	footer.add_child(_protagonist_label)

	var back := Button.new()
	back.text = "返回設定"
	back.custom_minimum_size = Vector2(120, 40)
	back.pressed.connect(func() -> void:
		overlay.visible = false
		_settings_panel.visible = true
		_settings_panel.move_to_front()
	)
	footer.add_child(back)

	var done := Button.new()
	done.text = "完成"
	done.custom_minimum_size = Vector2(100, 40)
	done.pressed.connect(func() -> void:
		overlay.visible = false
		_show_home()
	)
	footer.add_child(done)
	_refresh_protagonist_cards()
	return overlay


func _on_pick_cover_protagonist(id: int) -> void:
	_apply_cover_protagonist(id, true)
	if _protagonist_label:
		_protagonist_label.text = "已套用：%s" % MangqiCornerCast.display_name(id)


func _refresh_protagonist_cards() -> void:
	for card in _protagonist_cards:
		if card == null or not is_instance_valid(card):
			continue
		var cid: int = int(card.get_meta("cast_id", -1))
		card.add_theme_stylebox_override("panel", _character_card_style(cid == _cover_protagonist_id))
	if _protagonist_label:
		_protagonist_label.text = "目前封面：%s" % MangqiCornerCast.display_name(_cover_protagonist_id)


func _build_setup_overlay() -> Control:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := PanelContainer.new()
	var st: StyleBoxFlat = MangqiArtTheme.panel_style(true)
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size = Vector2(540, 560)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var hdr := Label.new()
	hdr.text = "經典盲棋（對局設定）"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 24)
	hdr.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
	v.add_child(hdr)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(mode_row)

	var mode_group := ButtonGroup.new()
	_setup_mode_pvai = Button.new()
	_setup_mode_pvai.text = "玩家 vs AI"
	_setup_mode_pvai.toggle_mode = true
	_setup_mode_pvai.button_group = mode_group
	_setup_mode_pvai.button_pressed = true
	_setup_mode_pvai.pressed.connect(func() -> void: _set_setup_mode(0))
	mode_row.add_child(_setup_mode_pvai)

	_setup_mode_pvp = Button.new()
	_setup_mode_pvp.text = "玩家 vs 玩家"
	_setup_mode_pvp.toggle_mode = true
	_setup_mode_pvp.button_group = mode_group
	_setup_mode_pvp.pressed.connect(func() -> void: _set_setup_mode(1))
	mode_row.add_child(_setup_mode_pvp)

	_setup_diff_row = HBoxContainer.new()
	_setup_diff_row.add_theme_constant_override("separation", 8)
	v.add_child(_setup_diff_row)
	var dl := Label.new()
	dl.text = "難度："
	dl.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	_setup_diff_row.add_child(dl)
	_setup_diff = OptionButton.new()
	_setup_diff_row.add_child(_setup_diff)
	_refresh_setup_diff_options()

	_setup_hidden_hint = Label.new()
	_setup_hidden_hint.text = ""
	_setup_hidden_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_setup_hidden_hint.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	_setup_hidden_hint.add_theme_font_size_override("font_size", 12)
	v.add_child(_setup_hidden_hint)

	var hint := Label.new()
	hint.text = "4×8 暗棋：先翻定紅黑，之後可翻暗子或走／吃明子。棋子大小為將＞車＞馬＞炮＞士＞象＞卒；大可吃小、同級互吃；卒可吃將、將不可吃卒；炮與其他子同一套階級吃法。吃光對方或對方無子可動即勝；吃將不立即勝。長捉達三警判負。可提和。登入後四角角色可投技能。"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	hint.add_theme_font_size_override("font_size", 13)
	v.add_child(hint)

	_setup_b_box = VBoxContainer.new()
	_setup_b_box.add_theme_constant_override("separation", 8)
	_setup_b_box.visible = false
	v.add_child(_setup_b_box)

	var ahdr := Label.new()
	ahdr.text = "甲方（目前登入）"
	ahdr.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	_setup_b_box.add_child(ahdr)
	_setup_a_info = Label.new()
	_setup_a_info.text = ""
	_setup_a_info.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	_setup_a_info.add_theme_font_size_override("font_size", 13)
	_setup_b_box.add_child(_setup_a_info)

	var bhdr := Label.new()
	bhdr.text = "乙方／玩家2 登入（須本機既有帳號）"
	bhdr.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	bhdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_setup_b_box.add_child(bhdr)

	_setup_b_user = LineEdit.new()
	_setup_b_user.placeholder_text = "乙方帳號"
	_setup_b_user.custom_minimum_size = Vector2(0, 36)
	_setup_b_box.add_child(_setup_b_user)

	_setup_b_pass = LineEdit.new()
	_setup_b_pass.placeholder_text = "乙方密碼"
	_setup_b_pass.secret = true
	_setup_b_pass.custom_minimum_size = Vector2(0, 36)
	_setup_b_box.add_child(_setup_b_pass)

	_setup_b_char_row = HBoxContainer.new()
	_setup_b_char_row.add_theme_constant_override("separation", 6)
	_setup_b_char_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_setup_b_box.add_child(_setup_b_char_row)
	_refresh_b_character_picker()

	_setup_error = Label.new()
	_setup_error.text = ""
	_setup_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_setup_error.add_theme_color_override("font_color", MangqiArtTheme.WARN)
	v.add_child(_setup_error)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(actions)

	_setup_start_btn = Button.new()
	_setup_start_btn.text = "開始對局"
	_setup_start_btn.custom_minimum_size = Vector2(120, 40)
	_setup_start_btn.pressed.connect(_on_setup_start)
	actions.add_child(_setup_start_btn)
	_refresh_setup_start_enabled()

	var back := Button.new()
	back.text = "返回"
	back.custom_minimum_size = Vector2(100, 40)
	back.pressed.connect(func() -> void:
		_setup_panel.visible = false
		_character_select_panel.visible = true
		_refresh_character_select_ui()
	)
	actions.add_child(back)
	return overlay



func _style_home_chrome() -> void:
	# Overlays keep Style C; home login uses paper/ink chrome.
	_style_login_paper_chrome()
	_style_buttons_under(_leaderboard_panel)
	_style_buttons_under(_settings_panel)
	_style_buttons_under(_setup_panel)
	_style_buttons_under(_character_select_panel)
	_style_buttons_under(_mode_select_panel)
	_style_buttons_under(_four_setup_panel)
	if _four_cast_panel:
		_style_buttons_under(_four_cast_panel)


func _login_paper_panel_style() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	# login_layout.json: cream #FFF8E7 α≈0.94, border #634033 w=3, radius 26, drop shadow
	st.bg_color = Color(1.0, 0.973, 0.906, 0.94)
	st.border_color = Color(0.388, 0.251, 0.200, 1.0)
	st.border_width_left = 3
	st.border_width_right = 3
	st.border_width_top = 3
	st.border_width_bottom = 3
	st.corner_radius_top_left = 26
	st.corner_radius_top_right = 26
	st.corner_radius_bottom_left = 26
	st.corner_radius_bottom_right = 26
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 16
	st.content_margin_bottom = 16
	st.shadow_color = Color(0.12, 0.08, 0.05, 0.45)
	st.shadow_size = 12
	st.shadow_offset = Vector2(0, 6)
	return st


func _style_login_line_edit(edit: LineEdit) -> void:
	var ink := Color(0.18, 0.15, 0.12)
	edit.add_theme_color_override("font_color", ink)
	edit.add_theme_color_override("font_placeholder_color", Color(0.45, 0.40, 0.32, 0.75))
	edit.add_theme_color_override("caret_color", ink)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(1.0, 0.97, 0.90, 0.72)
	normal.border_color = Color(0.40, 0.30, 0.18, 0.70)
	normal.border_width_left = 1
	normal.border_width_right = 1
	normal.border_width_top = 1
	normal.border_width_bottom = 1
	normal.corner_radius_top_left = 4
	normal.corner_radius_top_right = 4
	normal.corner_radius_bottom_left = 4
	normal.corner_radius_bottom_right = 4
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 4
	normal.content_margin_bottom = 4
	var focus := normal.duplicate() as StyleBoxFlat
	focus.border_color = Color(0.55, 0.22, 0.16, 0.95)
	focus.border_width_left = 2
	focus.border_width_right = 2
	focus.border_width_top = 2
	focus.border_width_bottom = 2
	edit.add_theme_stylebox_override("normal", normal)
	edit.add_theme_stylebox_override("focus", focus)
	edit.add_theme_stylebox_override("read_only", normal)


func _style_login_paper_chrome() -> void:
	_apply_paper_button(_btn_new, false)
	_apply_paper_button(_btn_existing, false)
	_apply_paper_button(_confirm_btn, true)
	_apply_paper_button(_logout_btn, false)
	_emphasize_start_button()
	_style_paper_buttons_under(_home_root)


func _style_paper_buttons_under(node: Node) -> void:
	if node == null:
		return
	if node is Button and node.has_meta("login_paper") and node != _btn_new and node != _btn_existing and node != _confirm_btn and node != _logout_btn and node != _start_btn:
		_apply_paper_button(node as Button, bool(node.get_meta("login_primary_ink", false)))
	for c in node.get_children():
		_style_paper_buttons_under(c)


func _apply_paper_button(btn: Button, primary: bool) -> void:
	if btn == null:
		return
	btn.add_theme_font_size_override("font_size", 15)
	var ink := Color(0.18, 0.15, 0.12)
	var wood := Color(0.388, 0.251, 0.200)  # #634033 panel border
	var normal := StyleBoxFlat.new()
	if primary:
		normal.bg_color = Color(0.86, 0.78, 0.62, 1.0)
		normal.border_color = wood
	else:
		# Solid cream — Jacky: 排行榜／設定 must not use transparent fill
		normal.bg_color = Color(1.0, 0.973, 0.906, 1.0)  # #FFF8E7
		normal.border_color = wood
	normal.border_width_left = 2
	normal.border_width_right = 2
	normal.border_width_top = 2
	normal.border_width_bottom = 2
	normal.corner_radius_top_left = 8
	normal.corner_radius_top_right = 8
	normal.corner_radius_bottom_left = 8
	normal.corner_radius_bottom_right = 8
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.90, 0.82, 0.66, 1.0) if primary else Color(0.99, 0.94, 0.84, 1.0)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.78, 0.68, 0.50, 1.0) if primary else Color(0.92, 0.86, 0.74, 1.0)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := normal
		if state == "hover":
			box = hover
		elif state == "pressed":
			box = pressed
		btn.add_theme_stylebox_override(state, box)
	btn.add_theme_color_override("font_color", ink)
	btn.add_theme_color_override("font_hover_color", ink)
	btn.add_theme_color_override("font_pressed_color", ink)
	btn.add_theme_color_override("font_disabled_color", Color(0.50, 0.45, 0.38))



func _emphasize_start_button() -> void:
	if _start_btn == null:
		return
	_start_btn.custom_minimum_size = Vector2(200, 48)
	_start_btn.add_theme_font_size_override("font_size", 22)
	# Cinnabar seal — stands out on xuan paper
	var face := Color(0.98, 0.94, 0.88)
	_start_btn.add_theme_color_override("font_color", face)
	_start_btn.add_theme_color_override("font_hover_color", face)
	_start_btn.add_theme_color_override("font_pressed_color", face)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.72, 0.20, 0.16, 0.96)
	normal.border_color = Color(0.42, 0.12, 0.10, 0.95)
	normal.border_width_left = 2
	normal.border_width_right = 2
	normal.border_width_top = 2
	normal.border_width_bottom = 2
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6
	normal.content_margin_left = 24
	normal.content_margin_right = 24
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.80, 0.28, 0.20, 0.98)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.58, 0.14, 0.12, 0.98)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := normal
		if state == "hover":
			box = hover
		elif state == "pressed":
			box = pressed
		_start_btn.add_theme_stylebox_override(state, box)

func _style_buttons_under(node: Node) -> void:
	if node == null:
		return
	if node is Button and not node.has_meta("character_hit"):
		var primary: bool = node.text in ["開始", "開始對局", "註冊並登入", "登入", "確認並開局"]
		MangqiArtTheme.apply_outline_button(node, primary)
	for c in node.get_children():
		_style_buttons_under(c)

func _player_rating_or_zero() -> int:
	if accounts == null or not accounts.is_logged_in():
		return 0
	return int(accounts.current_player["rating"])

func _refresh_setup_diff_options() -> void:
	if _setup_diff == null:
		return
	# WEB_THREE_CHAO_DIFF5_GROK：經典只留 超 Sai／難5／Grok。預設 超 Sai。
	# item id＝AiLevel：CHAO_SAI=12、DIFF5=11、MID=1。純 Sai／GPT／DIFF1–4 不上選單。
	var prev_id: int = _setup_diff.get_selected_id() if _setup_diff.item_count > 0 else int(MangqiMatchSession.AiLevel.CHAO_SAI)
	_setup_diff.clear()
	_setup_diff.add_item(MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.CHAO_SAI), int(MangqiMatchSession.AiLevel.CHAO_SAI))
	_setup_diff.add_item(MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.DIFF5), int(MangqiMatchSession.AiLevel.DIFF5))
	_setup_diff.add_item(MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.MID), int(MangqiMatchSession.AiLevel.MID))
	if _setup_hidden_hint != null:
		_setup_hidden_hint.text = ""
	# 僅保留 12／11／1；其餘舊 id → 超 Sai
	if prev_id not in [int(MangqiMatchSession.AiLevel.CHAO_SAI), int(MangqiMatchSession.AiLevel.DIFF5), int(MangqiMatchSession.AiLevel.MID)]:
		prev_id = int(MangqiMatchSession.AiLevel.CHAO_SAI)
	var found := false
	for i in _setup_diff.item_count:
		if _setup_diff.get_item_id(i) == prev_id:
			_setup_diff.select(i)
			found = true
			break
	if not found:
		_setup_diff.select(0)  # 超 Sai(CHAO_SAI)

func _refresh_b_character_picker() -> void:
	if _setup_b_char_row == null:
		return
	for c in _setup_b_char_row.get_children():
		_setup_b_char_row.remove_child(c)
		c.queue_free()
	if selected_character_b_id == selected_character_id or not MangqiCornerCast.is_valid_id(selected_character_b_id):
		selected_character_b_id = -1
	for e in MangqiCornerCast.catalog():
		var cid: int = int(e["id"])
		var btn := Button.new()
		var taken: bool = cid == selected_character_id
		if taken:
			btn.text = "%s（已選）" % str(e["name"])
			btn.disabled = true
		else:
			btn.text = str(e["name"])
		btn.toggle_mode = not taken
		btn.focus_mode = Control.FOCUS_NONE
		btn.set_pressed_no_signal(cid == selected_character_b_id)
		var pick_id := cid
		btn.pressed.connect(func() -> void:
			_select_b_character(pick_id)
		)
		_setup_b_char_row.add_child(btn)
		MangqiArtTheme.apply_outline_button(btn, cid == selected_character_b_id and not taken)
	_refresh_setup_start_enabled()

func _select_b_character(id: int) -> void:
	if id == selected_character_id or not MangqiCornerCast.is_valid_id(id):
		selected_character_b_id = -1
		_setup_error.text = "不可選已選的角色"
	else:
		selected_character_b_id = id
		if _setup_error != null and _setup_error.text.begins_with("不可選"):
			_setup_error.text = ""
	_refresh_b_character_picker()

func _refresh_setup_start_enabled() -> void:
	if _setup_start_btn == null:
		return
	if _setup_match_mode == 1:
		_setup_start_btn.disabled = not MangqiMatchSession.pvp_seats_have_distinct_characters(
			selected_character_id, selected_character_b_id
		)
	else:
		_setup_start_btn.disabled = false


func _refresh_pvp_a_info(label: Label) -> void:
	if label == null:
		return
	if accounts != null and accounts.is_logged_in():
		label.text = str(accounts.current_player["username"])
	elif _is_web_guest_mode():
		label.text = "訪客"
	else:
		label.text = "（未登入 — 請先回主頁登入甲方）"

func _set_setup_mode(mode: int) -> void:
	_setup_match_mode = mode
	_setup_error.text = ""
	_setup_mode_pvai.button_pressed = (mode == 0)
	_setup_mode_pvp.button_pressed = (mode == 1)
	_setup_diff_row.visible = (mode == 0)
	_setup_b_box.visible = (mode == 1)
	if mode == 1:
		_refresh_pvp_a_info(_setup_a_info)
		_refresh_b_character_picker()
	_refresh_setup_start_enabled()

func _on_setup_start() -> void:
	if not accounts.is_logged_in() and not _is_web_guest_mode():
		_setup_error.text = "請先登入"
		return
	var level: MangqiMatchSession.AiLevel = MangqiMatchSession.AiLevel.CHAO_SAI
	var diff_id: int = _setup_diff.get_selected_id() if _setup_diff.item_count > 0 else MangqiMatchSession.AiLevel.CHAO_SAI
	match diff_id:
		MangqiMatchSession.AiLevel.CHAO_SAI:
			level = MangqiMatchSession.AiLevel.CHAO_SAI
		MangqiMatchSession.AiLevel.DIFF5:
			level = MangqiMatchSession.AiLevel.DIFF5
		MangqiMatchSession.AiLevel.MID:
			level = MangqiMatchSession.AiLevel.MID
		_:
			# 舊 GPT／純 Sai／DIFF1–4／Gemini 等 → 超 Sai
			level = MangqiMatchSession.AiLevel.CHAO_SAI
	var match_mode := MangqiMatchSession.Mode.PVAI
	var player_b := ""
	if _setup_match_mode == 1:
		match_mode = MangqiMatchSession.Mode.PVP
		var b_user := _setup_b_user.text.strip_edges()
		var b_pass := _setup_b_pass.text
		if _is_web_guest_mode() and not accounts.is_logged_in():
			# Web 同機訪客座位：可不登入；空白乙方＝「訪客B」
			if b_user.is_empty():
				b_user = "訪客B"
			if not MangqiMatchSession.pvp_seats_have_distinct_characters(selected_character_id, selected_character_b_id):
				_setup_error.text = "須選擇不同的角色"
				_refresh_setup_start_enabled()
				return
			player_b = b_user
		else:
			if b_user.is_empty() or b_pass.is_empty():
				_setup_error.text = "請輸入乙方帳號與密碼"
				return
			var a_user := str(accounts.current_player["username"])
			if b_user.to_lower() == a_user.to_lower():
				_setup_error.text = "乙方不可與自己相同"
				return
			if not accounts.try_verify_credentials(b_user, b_pass):
				_setup_error.text = "乙方帳號或密碼錯誤"
				return
			if accounts.try_get_rating(b_user) == null:
				_setup_error.text = "乙方帳號或密碼錯誤"
				return
			if not MangqiMatchSession.pvp_seats_have_distinct_characters(selected_character_id, selected_character_b_id):
				_setup_error.text = "須選擇不同的角色"
				_refresh_setup_start_enabled()
				return
			player_b = b_user
	_setup_panel.visible = false
	_open_match_configured(level, match_mode, player_b)

func _set_mode(mode: AuthMode) -> void:
	_mode = mode
	_error_label.text = ""
	_error_label.visible = false
	_btn_new.button_pressed = (mode == AuthMode.REGISTER)
	_btn_existing.button_pressed = (mode == AuthMode.LOGIN)
	if mode == AuthMode.REGISTER:
		_confirm_btn.text = "註冊並登入"
	else:
		_confirm_btn.text = "登入"

func _on_confirm() -> void:
	if _busy:
		return
	var user := _user_edit.text.strip_edges()
	var pw := _pass_edit.text
	if user.is_empty() or pw.is_empty():
		_error_label.text = "請輸入帳號與密碼"
		_error_label.visible = true
		return
	_busy = true
	_confirm_btn.disabled = true
	var ok := false
	if _mode == AuthMode.REGISTER:
		ok = accounts.register(user, pw)
		if not ok:
			_error_label.text = "帳號已存在或無效"
			_error_label.visible = true
	else:
		ok = accounts.login(user, pw)
		if not ok:
			_error_label.text = "帳號或密碼錯誤"
			_error_label.visible = true
	_busy = false
	_confirm_btn.disabled = false
	if ok:
		_error_label.text = ""
		_error_label.visible = false
		_pass_edit.text = ""
		_refresh_auth_ui()

func _on_logout() -> void:
	accounts.logout()
	_need_login_hint.text = ""
	_need_login_hint.visible = false
	_refresh_auth_ui()
	_refresh_duo_login_ui()
	# 登出後留在登入版面，方便換號／訪客再開始
	if _solo_login_wrap and _solo_login_wrap.visible:
		_show_solo_login()

func _on_start() -> void:
	if not accounts.is_logged_in() and not _is_web_guest_mode():
		_need_login_hint.text = "請先登入"
		_need_login_hint.visible = true
		return
	_open_mode_select_from_cover()

func _on_open_leaderboard() -> void:
	_hide_solo_login()
	_hide_duo_login()
	_refresh_leaderboard()
	_home_root.visible = true
	_match_host.visible = false
	_settings_panel.visible = false
	_leaderboard_panel.visible = true
	_leaderboard_panel.move_to_front()

func _on_open_settings() -> void:
	_hide_solo_login()
	_hide_duo_login()
	_leaderboard_panel.visible = false
	_match_host.visible = false
	_home_root.visible = true
	if _protagonist_panel:
		_protagonist_panel.visible = false
	_settings_panel.visible = true
	_settings_panel.move_to_front()

func _refresh_leaderboard() -> void:
	for c in _lb_list.get_children():
		c.queue_free()
	var rows: Array = accounts.get_leaderboard()
	_lb_empty.visible = rows.is_empty()
	var me := ""
	if accounts.is_logged_in():
		me = str(accounts.current_player["username"]).to_lower()
	var rank := 1
	for row in rows:
		var line := Label.new()
		var uname: String = str(row["username"])
		line.text = "%d｜%s" % [rank, uname]
		line.add_theme_font_size_override("font_size", 16)
		if me != "" and uname.to_lower() == me:
			line.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
		else:
			line.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
		_lb_list.add_child(line)
		rank += 1

func _refresh_auth_ui() -> void:
	_refresh_setup_diff_options()
	var logged: bool = accounts.is_logged_in()
	_auth_box.visible = not logged
	_logged_box.visible = logged
	if logged:
		_user_label.text = "目前：%s" % str(accounts.current_player["username"])
		_rating_label.text = ""
		_rating_label.visible = false
		_need_login_hint.text = ""
	else:
		_rating_label.text = ""
		_rating_label.visible = false
		_set_mode(_mode)

func _show_home() -> void:
	if school_flow_return.is_valid():
		var cb: Callable = school_flow_return
		school_flow_return = Callable()
		cb.call()
		return
	_home_root.visible = true
	_match_host.visible = false
	_leaderboard_panel.visible = false
	_settings_panel.visible = false
	if _protagonist_panel:
		_protagonist_panel.visible = false
	if _duo_login_panel:
		_duo_login_panel.visible = false
	_hide_solo_login()
	_pending_cover_flow = 0
	if _cover_menu:
		_cover_menu.visible = true
	if _setup_panel:
		_setup_panel.visible = false
	if _character_select_panel:
		_character_select_panel.visible = false
	if _mode_select_panel:
		_mode_select_panel.visible = false
	if _four_setup_panel:
		_four_setup_panel.visible = false
	if _four_cast_panel:
		_four_cast_panel.visible = false
	if _stack_setup_panel:
		_stack_setup_panel.visible = false
	if _stack_match_ui != null:
		_stack_match_ui.visible = false
	if _kam_setup_panel:
		_kam_setup_panel.visible = false
	if _kam_match_ui != null:
		_kam_match_ui.visible = false
	_refresh_auth_ui()

## 給 home_flow 選角頁「確定」用：只映射已選項，再呼叫現有開局 API，不另寫對局流程。
## mode：0 經典盲棋、1 四人盲棋、2 立體盲棋（體 = U+9AD4）、3 冚棋（冚 = U+519A，冖下為山；勿用形近誤字）。
## diff：0 高、1 中、2 低。畫面只寫高／中／低，不寫引擎名。經典主選單三檔（超 Sai／難5／Grok）不變。
## 經典：高＝CHAO_SAI（超 Sai）、中＝DIFF5（難 5）、低＝GEMINI（新 Gemini）。
## 四人無 DIFF5／CHAO_SAI：高＝HARD（超Sai）、中＝SAI（純 Sai）、低＝MID（Grok）。
## 冚棋：高＝HARD（Grok 研究引擎）、中＝GEMINI（Gemini 研究引擎）、低＝MID（舊中檔）。
## 冚棋不帶角色技能（僅顯示用頭像）。立體學校 高／中／低接到 stack_ai 薄參數（雙人仍跳過難度）。
## 四人／立體／冚若無本輪分座介面，用該模式現有預設開局。
func _bind_match_navigation(ui) -> void:
	if ui == null:
		return
	if ui.has_method("configure_tournament"):
		ui.configure_tournament(school_flow_tournament)
	if ui.has_method("configure_tournament_opponents"):
		if school_flow_tournament:
			ui.configure_tournament_opponents(school_flow_opponent_ids)
		else:
			ui.configure_tournament_opponents(PackedStringArray())
	if ui.has_method("set_tournament_hud"):
		ui.set_tournament_hud(_tournament_hud_text if school_flow_tournament else "")
	# Re-apply names/busts now that opponent ids are set (open_* may have painted first).
	if ui.has_method("_refresh"):
		ui._refresh()
	elif ui.has_method("_refresh_hud"):
		ui._refresh_hud()
	if ui.has_method("_apply_seat_chrome"):
		for s in range(4):
			ui._apply_seat_chrome(s)
	if ui.has_method("_refresh_open_line"):
		ui._refresh_open_line()
	if school_flow_tournament and ui.has_signal("tournament_closed") and not ui.has_meta("tournament_closed_connected"):
		ui.set_meta("tournament_closed_connected", true)
		ui.tournament_closed.connect(func() -> void:
			_emit_tournament_advance(ui, false)
		)
	if ui.has_signal("request_home") and not ui.has_meta("home_signal_bound_ux234"):
		ui.set_meta("home_signal_bound_ux234", true)
		# Existing connections still fire; those are patched to call _on_match_request_home.


func _on_match_request_home(ui) -> void:
	if school_flow_tournament:
		_emit_tournament_advance(ui, true)
		return
	if ui:
		ui.visible = false
	_show_home()


func _emit_tournament_advance(ui, mid_leave: bool) -> void:
	# Reused match UI may still have a tournament_closed connection from a prior
	# tournament game. School practice must never record into the tournament.
	if not school_flow_tournament:
		return
	var result := "loss"
	var finished := false
	if ui != null and ui.has_method("human_match_result"):
		var r := str(ui.human_match_result())
		if r != "":
			result = r
			finished = true
	if mid_leave and not finished:
		result = "loss"
	if has_signal("tournament_advance"):
		tournament_advance.emit(result)



func set_tournament_hud(text: String) -> void:
	_tournament_hud_text = text
	for ui in [_match_ui, _four_match_ui, _stack_match_ui, _kam_match_ui]:
		if ui != null and is_instance_valid(ui) and ui.has_method("set_tournament_hud"):
			ui.set_tournament_hud(text)


func start_school_flow_match(mode: int, duo: bool, diff: int, char_id: int, char_b_id: int = -1, pairing: int = -1) -> void:
	if not accounts.is_logged_in():
		force_web_guest = true
	selected_character_id = char_id if MangqiCornerCast.is_valid_id(char_id) else MangqiCornerCast.DEFAULT_ID
	if duo and MangqiMatchSession.pvp_seats_have_distinct_characters(selected_character_id, char_b_id):
		selected_character_b_id = char_b_id
	else:
		selected_character_b_id = -1
	var classic_level: MangqiMatchSession.AiLevel = _school_flow_classic_level(diff)
	var four_level: MangqiFourMatchSession.AiLevel = _school_flow_four_level(diff)
	var kam_level: MangqiKamSession.AiLevel = _school_flow_kam_level(diff)
	match mode:
		0:
			if duo:
				_open_match_configured(classic_level, MangqiMatchSession.Mode.PVP, "訪客B")
			else:
				_open_match_configured(classic_level, MangqiMatchSession.Mode.PVAI, "")
		1:
			var seats: Array = ["", "", "", ""]
			var four_mode: MangqiFourMatchSession.Mode = MangqiFourMatchSession.Mode.PVAI
			var empty_ai := false
			if duo:
				seats = _school_flow_four_pairing_seats(pairing)
				empty_ai = true
				# Opp-human pairings are mixed PVP (AI still fills empty seats). Same-team is PVAI.
				if str(seats[1]) != "" or str(seats[3]) != "":
					four_mode = MangqiFourMatchSession.Mode.PVP
			var p2_seat: int = _school_flow_four_p2_seat(pairing) if duo else -1
			var cast_ids: Array = _school_flow_four_cast(selected_character_id, selected_character_b_id if duo else -1, p2_seat)
			_open_four_match(four_level, four_mode, seats, cast_ids, empty_ai)
		2:
			# 立體盲棋：PvAI 傳學校 高／中／低；雙人熱座跳過難度。技能仍只配甲方。
			if duo:
				_open_stack_match(MangqiStackSession.Mode.HOTSEAT, "訪客B")
			else:
				_open_stack_match(MangqiStackSession.Mode.PVAI, "", diff)
		3:
			# 冚棋：不呼叫 configure_character、不開技能；僅傳顯示用角色 id 給頭像。
			if duo:
				_open_kam_match(MangqiKamSession.Mode.HOTSEAT, kam_level, "訪客B")
			else:
				_open_kam_match(MangqiKamSession.Mode.PVAI, kam_level, "")
		_:
			_open_match_configured(classic_level, MangqiMatchSession.Mode.PVAI, "")
	_bind_open_match_uis()


func _bind_open_match_uis() -> void:
	for ui in [_match_ui, _four_match_ui, _stack_match_ui, _kam_match_ui]:
		_bind_match_navigation(ui)


func _school_flow_classic_level(diff: int) -> MangqiMatchSession.AiLevel:
	match diff:
		0:
			return MangqiMatchSession.AiLevel.CHAO_SAI
		2:
			return MangqiMatchSession.AiLevel.GEMINI
		_:
			return MangqiMatchSession.AiLevel.DIFF5


func _school_flow_four_level(diff: int) -> MangqiFourMatchSession.AiLevel:
	# 四人無 DIFF5／CHAO_SAI：高→HARD（超Sai）、中→SAI（純 Sai，最接近難 5 的既有檔）、低→MID（Grok）。
	match diff:
		0:
			return MangqiFourMatchSession.AiLevel.HARD
		2:
			return MangqiFourMatchSession.AiLevel.MID
		_:
			return MangqiFourMatchSession.AiLevel.SAI


func _school_flow_kam_level(diff: int) -> MangqiKamSession.AiLevel:
	# 冚棋：高＝HARD（Grok 研究引擎）、中＝GEMINI（Gemini 研究引擎）、低＝MID（舊中檔）。
	match diff:
		0:
			return MangqiKamSession.AiLevel.HARD
		2:
			return MangqiKamSession.AiLevel.MID
		_:
			return MangqiKamSession.AiLevel.GEMINI


func _school_flow_four_p2_seat(pairing: int) -> int:
	# 0 玩家合作 → PR(2)；1 玩家對戰 → OR(3)
	if pairing == 1:
		return 3
	return 2


func _school_flow_four_pairing_seats(pairing: int) -> Array:
	## Seat order [PL, OL, PR, OR]. P1 always seat 0. Empty = AI (no teammate co-control).
	var p1 := "玩家一"
	if accounts != null and accounts.is_logged_in():
		p1 = str(accounts.current_player["username"])
	var p2 := "玩家二"
	if pairing == 1:
		return [p1, "", "", p2]
	return [p1, "", p2, ""]


func _school_flow_four_cast(id_a: int, id_b: int, p2_seat: int = -1) -> Array:
	## 已選角色給玩家席，其餘席位補齊四個不重複 CornerCast id。
	if p2_seat < 0:
		var ids: Array = []
		if MangqiCornerCast.is_valid_id(id_a):
			ids.append(id_a)
		if MangqiCornerCast.is_valid_id(id_b) and id_b != id_a:
			ids.append(id_b)
		for i in 4:
			if i not in ids:
				ids.append(i)
			if ids.size() == 4:
				break
		return ids
	var seats: Array = [-1, -1, -1, -1]
	if MangqiCornerCast.is_valid_id(id_a):
		seats[0] = id_a
	if MangqiCornerCast.is_valid_id(id_b) and id_b != id_a and p2_seat >= 0 and p2_seat < 4:
		seats[p2_seat] = id_b
	for i in 4:
		if i in seats:
			continue
		for s in 4:
			if int(seats[s]) < 0:
				seats[s] = i
				break
	return seats


func _open_match_configured(level: MangqiMatchSession.AiLevel, match_mode: MangqiMatchSession.Mode, player_b: String = "") -> void:
	_leaderboard_panel.visible = false
	_settings_panel.visible = false
	if _setup_panel:
		_setup_panel.visible = false
	if _character_select_panel:
		_character_select_panel.visible = false
	if _mode_select_panel:
		_mode_select_panel.visible = false
	if _four_setup_panel:
		_four_setup_panel.visible = false
	if _four_cast_panel:
		_four_cast_panel.visible = false
	_home_root.visible = false
	_match_host.visible = true
	if _stack_match_ui != null:
		_stack_match_ui.visible = false
	if _four_match_ui != null:
		_four_match_ui.visible = false
	if _kam_match_ui != null:
		_kam_match_ui.visible = false
	if _kam_setup_panel:
		_kam_setup_panel.visible = false
	if _match_ui == null:
		_match_ui = _MainUiScript.new()
		_match_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_match_host.add_child(_match_ui)
		if _match_ui.has_signal("match_settled"):
			_match_ui.match_settled.connect(_on_match_settled)
		# Classic "返回" lives in 選項; do not inject a top-right 回主頁 (it would cover the right bust).
		if _match_ui.has_signal("request_home"):
			_match_ui.request_home.connect(func() -> void:
				_on_match_request_home(_match_ui)
			)
	else:
		_match_ui.visible = true
	if _match_ui.has_method("configure_accounts"):
		_match_ui.configure_accounts(accounts, player_b)
	if _match_ui.has_method("configure_character"):
		if match_mode == MangqiMatchSession.Mode.PVP:
			_match_ui.configure_character(selected_character_id, selected_character_b_id)
		else:
			_match_ui.configure_character(selected_character_id, -1)
	if _match_ui.has_method("start_configured_match"):
		_match_ui.start_configured_match(level, match_mode, player_b)

func _inject_back_button() -> void:
	if _match_ui == null:
		return
	# Add a small "回主頁" button at top-right if not already present
	if _match_ui.has_meta("home_back_injected"):
		return
	_match_ui.set_meta("home_back_injected", true)
	var back := Button.new()
	back.text = "回主頁"
	back.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	back.offset_left = -110
	back.offset_top = 8
	back.offset_right = -16
	back.offset_bottom = 40
	back.pressed.connect(func() -> void:
		_show_home()
	)
	_match_ui.add_child(back)

func _on_match_settled(_new_rating) -> void:
	_refresh_auth_ui()


func _refresh_four_diff_options() -> void:
	if _four_setup_diff == null:
		return
	# id 對齊 enum：0GPT 1Grok 2Sai；無 Gemini／隱藏／豆包。預設 Grok。
	var prev_id: int = _four_setup_diff.get_selected_id() if _four_setup_diff.item_count > 0 else 1
	_four_setup_diff.clear()
	_four_setup_diff.add_item(MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.EASY), 0)
	_four_setup_diff.add_item(MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.MID), 1)
	_four_setup_diff.add_item(MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.HARD), 2)
	# 舊 Gemini／豆包／隱藏／難度1–5 id → Grok
	if prev_id in [3, 4, 5, 6, 7, 8, 9, 10, 11]:
		prev_id = 1
	var found := false
	for i in _four_setup_diff.item_count:
		if _four_setup_diff.get_item_id(i) == prev_id:
			_four_setup_diff.select(i)
			found = true
			break
	if not found:
		_four_setup_diff.select(1)  # Grok(MID)


func _build_four_cast_overlay() -> Control:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	# Align shell / card sizes with classic cast UI (790×548).
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", MangqiArtTheme.panel_style(true))
	card.custom_minimum_size = Vector2(790, 548)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	_four_cast_title = Label.new()
	_four_cast_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_four_cast_title.add_theme_font_size_override("font_size", 30)
	_four_cast_title.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
	v.add_child(_four_cast_title)
	var sub := Label.new()
	sub.text = "四角不能重複。次序：玩家左半｜玩家2或電腦左半｜玩家右半｜玩家2或電腦右半"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	sub.add_theme_font_size_override("font_size", 13)
	v.add_child(sub)
	_four_cast_note = Label.new()
	_four_cast_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_four_cast_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_four_cast_note.add_theme_font_size_override("font_size", 16)
	_four_cast_note.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	v.add_child(_four_cast_note)
	_four_cast_grid = GridContainer.new()
	_four_cast_grid.columns = 2
	_four_cast_grid.add_theme_constant_override("h_separation", 10)
	_four_cast_grid.add_theme_constant_override("v_separation", 10)
	_four_cast_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_four_cast_grid)
	_four_cast_error = Label.new()
	_four_cast_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_four_cast_error.add_theme_color_override("font_color", MangqiArtTheme.WARN)
	v.add_child(_four_cast_error)
	var back := Button.new()
	back.text = "返回"
	back.custom_minimum_size = Vector2(100, 36)
	back.pressed.connect(func() -> void:
		_four_cast_panel.visible = false
		_four_setup_panel.visible = true
	)
	v.add_child(back)
	return overlay


func _begin_four_cast(level: MangqiFourMatchSession.AiLevel, match_mode: MangqiFourMatchSession.Mode, seats_or_b) -> void:
	_four_cast_level = level
	_four_cast_mode = match_mode
	if typeof(seats_or_b) == TYPE_ARRAY and seats_or_b.size() == 4:
		_four_cast_seats = seats_or_b.duplicate()
		_four_cast_player_b = str(seats_or_b[1])
	else:
		var a := str(accounts.current_player["username"]) if accounts.is_logged_in() else ""
		_four_cast_player_b = str(seats_or_b)
		_four_cast_seats = [a, _four_cast_player_b, "", ""]
	_four_cast_ids = [-1, -1, -1, -1]
	_four_cast_step = 0
	_four_cast_note.text = ""
	_four_cast_error.text = ""
	_four_cast_rng.randomize()
	_four_cast_panel.visible = true
	_four_cast_panel.move_to_front()
	_refresh_four_cast_ui()


func _four_cast_seat_label(step: int) -> String:
	match step:
		0:
			return "席1 玩家左半"
		1:
			return "席2 對手左半"
		2:
			return "席3 玩家右半"
		_:
			return "席4 對手右半"


func _four_cast_step_title() -> String:
	var seat_u := str(_four_cast_seats[_four_cast_step]) if _four_cast_seats.size() == 4 else ""
	if _four_cast_step_is_ai():
		return "%s — AI 隨機選角" % _four_cast_seat_label(_four_cast_step)
	if seat_u != "":
		return "%s — %s 選角" % [_four_cast_seat_label(_four_cast_step), seat_u]
	# Empty human-team seat co-controlled: still human picks (席3 empty → 席1兼選)
	return "%s — 選角" % _four_cast_seat_label(_four_cast_step)


func _four_cast_step_is_ai() -> bool:
	## AI only when that seat has no human username AND no teammate human to co-control.
	## Web 訪客全空席：對齊 session human_seat_count==0（PVAI 己方半盤為人、對手半盤 AI）。
	if _four_cast_seats.size() != 4:
		return _four_cast_mode != MangqiFourMatchSession.Mode.PVP and (_four_cast_step == 1 or _four_cast_step == 3)
	var named := 0
	for s in _four_cast_seats:
		if str(s).strip_edges() != "":
			named += 1
	if named == 0:
		if _four_cast_mode == MangqiFourMatchSession.Mode.PVP:
			return false
		return _four_cast_step == 1 or _four_cast_step == 3
	var step := _four_cast_step
	var u := str(_four_cast_seats[step]).strip_edges()
	if u != "":
		return false
	if step == 0 or step == 2:
		var other := 2 if step == 0 else 0
		return str(_four_cast_seats[other]).strip_edges() == ""
	var other2 := 3 if step == 1 else 1
	return str(_four_cast_seats[other2]).strip_edges() == ""


func _refresh_four_cast_ui() -> void:
	if _four_cast_title == null:
		return
	_four_cast_title.text = _four_cast_step_title()
	for c in _four_cast_grid.get_children():
		_four_cast_grid.remove_child(c)
		c.queue_free()
	# Same card layout / portrait size as classic cast UI.
	for e in MangqiCornerCast.catalog():
		var cid: int = int(e["id"])
		var taken := cid in _four_cast_ids
		var wrap := Control.new()
		wrap.custom_minimum_size = Vector2(365, 168)
		_four_cast_grid.add_child(wrap)

		var card := PanelContainer.new()
		card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.add_theme_stylebox_override("panel", _character_card_style(false))
		wrap.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		var portrait := TextureRect.new()
		portrait.custom_minimum_size = Vector2(156, 148)
		portrait.texture = _load_character_texture(cid)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if taken:
			portrait.modulate = Color(0.55, 0.55, 0.55, 1.0)
		row.add_child(portrait)

		var copy := VBoxContainer.new()
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		copy.add_theme_constant_override("separation", 4)
		row.add_child(copy)
		var name_label := Label.new()
		name_label.text = ("%s（已選）" % str(e["name"])) if taken else str(e["name"])
		name_label.add_theme_font_size_override("font_size", 28)
		name_label.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED if taken else MangqiArtTheme.TEXT_PRIMARY)
		copy.add_child(name_label)
		var desc := Label.new()
		desc.text = "不能再選" if taken else str(e["desc"])
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc.add_theme_font_size_override("font_size", 14)
		desc.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
		copy.add_child(desc)
		var skill := Label.new()
		skill.text = "特殊技能：%s" % str(e["skill_label"])
		skill.add_theme_font_size_override("font_size", 14)
		skill.add_theme_color_override("font_color", MangqiArtTheme.ACCENT if not taken else MangqiArtTheme.TEXT_MUTED)
		skill.size_flags_vertical = Control.SIZE_SHRINK_END
		copy.add_child(skill)

		var hit := Button.new()
		hit.flat = true
		hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var clear := StyleBoxFlat.new()
		clear.bg_color = Color(0, 0, 0, 0)
		hit.add_theme_stylebox_override("normal", clear)
		hit.add_theme_stylebox_override("pressed", clear)
		hit.add_theme_stylebox_override("focus", clear)
		var hover := StyleBoxFlat.new()
		hover.bg_color = Color(MangqiArtTheme.ACCENT.r, MangqiArtTheme.ACCENT.g, MangqiArtTheme.ACCENT.b, 0.06)
		hover.border_width_left = 1
		hover.border_width_right = 1
		hover.border_width_top = 1
		hover.border_width_bottom = 1
		hover.border_color = MangqiArtTheme.ACCENT
		hit.add_theme_stylebox_override("hover", hover)
		hit.disabled = taken or _four_cast_step_is_ai()
		var pick_id := cid
		hit.pressed.connect(func() -> void:
			_four_cast_choose(pick_id)
		)
		wrap.add_child(hit)
	if _four_cast_step_is_ai():
		call_deferred("_four_cast_ai_pick")


func _four_cast_choose(id: int) -> void:
	if _four_cast_step_is_ai():
		return
	if not MangqiCornerCast.is_valid_id(id):
		_four_cast_error.text = "此角色不能選"
		return
	if id in _four_cast_ids:
		_four_cast_error.text = "此角色已被選，不能重複"
		return
	_four_cast_error.text = ""
	_four_cast_ids[_four_cast_step] = id
	_four_cast_step += 1
	if _four_cast_step >= 4:
		_finish_four_cast()
		return
	_refresh_four_cast_ui()


func _four_cast_ai_pick() -> void:
	if not _four_cast_panel.visible or not _four_cast_step_is_ai():
		return
	var remain: Array = []
	for e in MangqiCornerCast.catalog():
		var cid: int = int(e["id"])
		if cid not in _four_cast_ids:
			remain.append(cid)
	if remain.is_empty():
		_four_cast_error.text = "沒有剩餘角色"
		return
	var pick: int = int(remain[_four_cast_rng.randi_range(0, remain.size() - 1)])
	var name := MangqiCornerCast.display_name(pick)
	var line := "AI（%s）選了：%s" % [_four_cast_seat_label(_four_cast_step), name]
	print("FOUR_AI_CAST step=%d pick=%s seats=%s" % [_four_cast_step, name, str(_four_cast_seats)])
	if _four_cast_note.text == "":
		_four_cast_note.text = line
	else:
		_four_cast_note.text = _four_cast_note.text + "　" + line
	_four_cast_ids[_four_cast_step] = pick
	_four_cast_step += 1
	if _four_cast_step >= 4:
		_finish_four_cast()
		return
	_refresh_four_cast_ui()


func _finish_four_cast() -> void:
	if not MangqiFourMatchSession.cast_ids_are_distinct(_four_cast_ids):
		_four_cast_error.text = "四角必須不重複"
		return
	_open_four_match(_four_cast_level, _four_cast_mode, _four_cast_seats.duplicate(), _four_cast_ids.duplicate())


func _on_choose_kam_mode() -> void:
	if _mode_select_panel:
		_mode_select_panel.visible = false
	_set_kam_setup_mode(_kam_setup_match_mode)
	_kam_setup_panel.visible = true
	_kam_setup_panel.move_to_front()


func _build_kam_setup_overlay() -> Control:
	## 冚棋（測試版）: PvAI 初中高 or hotseat dual login Elo.
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", MangqiArtTheme.panel_style(true))
	card.custom_minimum_size = Vector2(560, 620)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var hdr := Label.new()
	hdr.text = "冚棋（對局設定）"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 24)
	hdr.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
	v.add_child(hdr)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(mode_row)

	var mode_group := ButtonGroup.new()
	_kam_setup_mode_pvai = Button.new()
	_kam_setup_mode_pvai.text = "玩家 vs AI"
	_kam_setup_mode_pvai.toggle_mode = true
	_kam_setup_mode_pvai.button_group = mode_group
	_kam_setup_mode_pvai.button_pressed = true
	_kam_setup_mode_pvai.pressed.connect(func() -> void: _set_kam_setup_mode(0))
	mode_row.add_child(_kam_setup_mode_pvai)

	_kam_setup_mode_hotseat = Button.new()
	_kam_setup_mode_hotseat.text = "玩家vs玩家"
	_kam_setup_mode_hotseat.toggle_mode = true
	_kam_setup_mode_hotseat.button_group = mode_group
	_kam_setup_mode_hotseat.pressed.connect(func() -> void: _set_kam_setup_mode(1))
	mode_row.add_child(_kam_setup_mode_hotseat)

	_kam_setup_diff_row = HBoxContainer.new()
	_kam_setup_diff_row.add_theme_constant_override("separation", 8)
	_kam_setup_diff_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(_kam_setup_diff_row)
	var dl := Label.new()
	dl.text = "難度"
	dl.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	_kam_setup_diff_row.add_child(dl)
	_kam_setup_diff = OptionButton.new()
	_refresh_kam_diff_options()
	_kam_setup_diff_row.add_child(_kam_setup_diff)

	_kam_setup_hint = Label.new()
	_kam_setup_hint.text = "標準象棋棋盤。開局僅將／帥明子，其餘暗子洗亂蓋在原位；暗子第一步依「所在位置假定身份」走，走完或吃完即翻開成真身。明相／象與仕／士可過河。暗子被吃不亮給對方。將死、困斃或認輸為勝；長捉／長將超過 6 回判負；連續 40 步無吃子自動和。本模式不可用技能。"
	_kam_setup_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_kam_setup_hint.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	_kam_setup_hint.add_theme_font_size_override("font_size", 13)
	v.add_child(_kam_setup_hint)

	# Home 四角選角仍可見；進冚棋設定時明確標明本模式無效（不帶入 selected_character）。
	_kam_setup_no_cast_label = Label.new()
	_kam_setup_no_cast_label.name = "KamNoCastLabel"
	_kam_setup_no_cast_label.text = "本模式不可用技能。"
	_kam_setup_no_cast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kam_setup_no_cast_label.add_theme_font_size_override("font_size", 14)
	_kam_setup_no_cast_label.add_theme_color_override("font_color", MangqiArtTheme.WARN)
	v.add_child(_kam_setup_no_cast_label)

	_kam_setup_b_box = VBoxContainer.new()
	_kam_setup_b_box.add_theme_constant_override("separation", 8)
	_kam_setup_b_box.visible = false
	v.add_child(_kam_setup_b_box)
	var ahdr := Label.new()
	ahdr.text = "甲方（目前登入）"
	ahdr.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	_kam_setup_b_box.add_child(ahdr)
	_kam_setup_a_info = Label.new()
	_kam_setup_a_info.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	_kam_setup_a_info.add_theme_font_size_override("font_size", 13)
	_kam_setup_b_box.add_child(_kam_setup_a_info)
	var bhdr := Label.new()
	bhdr.text = "乙方／玩家2 登入（須本機既有帳號）"
	bhdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bhdr.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	_kam_setup_b_box.add_child(bhdr)
	_kam_setup_b_user = LineEdit.new()
	_kam_setup_b_user.placeholder_text = "乙方帳號"
	_kam_setup_b_user.custom_minimum_size = Vector2(0, 36)
	_kam_setup_b_box.add_child(_kam_setup_b_user)
	_kam_setup_b_pass = LineEdit.new()
	_kam_setup_b_pass.placeholder_text = "乙方密碼"
	_kam_setup_b_pass.secret = true
	_kam_setup_b_pass.custom_minimum_size = Vector2(0, 36)
	_kam_setup_b_box.add_child(_kam_setup_b_pass)

	_kam_setup_error = Label.new()
	_kam_setup_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_kam_setup_error.add_theme_color_override("font_color", MangqiArtTheme.WARN)
	v.add_child(_kam_setup_error)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(actions)
	var start_btn := Button.new()
	start_btn.text = "開始對局"
	start_btn.custom_minimum_size = Vector2(120, 40)
	start_btn.pressed.connect(_on_kam_setup_start)
	actions.add_child(start_btn)
	var back := Button.new()
	back.text = "返回"
	back.custom_minimum_size = Vector2(100, 40)
	back.pressed.connect(func() -> void:
		_kam_setup_panel.visible = false
		_mode_select_panel.visible = true
	)
	actions.add_child(back)
	return overlay


func _set_kam_setup_mode(mode: int) -> void:
	_kam_setup_match_mode = mode
	if _kam_setup_mode_pvai:
		_kam_setup_mode_pvai.button_pressed = (mode == 0)
	if _kam_setup_mode_hotseat:
		_kam_setup_mode_hotseat.button_pressed = (mode == 1)
	if _kam_setup_diff_row:
		_kam_setup_diff_row.visible = (mode == 0)
	if _kam_setup_b_box:
		_kam_setup_b_box.visible = (mode == 1)
	if mode == 1:
		_refresh_pvp_a_info(_kam_setup_a_info)
	if _kam_setup_error:
		_kam_setup_error.text = ""



func _refresh_kam_diff_options() -> void:
	if _kam_setup_diff == null:
		return
	# id: 0GPT 1Grok 2Sai；無隱藏。預設 Grok。
	var prev_id: int = _kam_setup_diff.get_selected_id() if _kam_setup_diff.item_count > 0 else 1
	_kam_setup_diff.clear()
	_kam_setup_diff.add_item(MangqiKamSession.difficulty_label(MangqiKamSession.AiLevel.EASY), 0)
	_kam_setup_diff.add_item(MangqiKamSession.difficulty_label(MangqiKamSession.AiLevel.MID), 1)
	_kam_setup_diff.add_item(MangqiKamSession.difficulty_label(MangqiKamSession.AiLevel.HARD), 2)
	if prev_id in [3, 4, 5, 6, 7, 8, 9, 10, 11]:
		prev_id = 1
	var found := false
	for i in _kam_setup_diff.item_count:
		if _kam_setup_diff.get_item_id(i) == prev_id:
			_kam_setup_diff.select(i)
			found = true
			break
	if not found:
		_kam_setup_diff.select(1)  # Grok(MID)


func _on_kam_setup_start() -> void:
	if not accounts.is_logged_in() and not _is_web_guest_mode():
		if _kam_setup_error:
			_kam_setup_error.text = "請先登入"
		return
	var match_mode := MangqiKamSession.Mode.PVAI
	var level := MangqiKamSession.AiLevel.MID
	var player_b := ""
	if _kam_setup_match_mode == 1:
		match_mode = MangqiKamSession.Mode.HOTSEAT
		var b_user := _kam_setup_b_user.text.strip_edges() if _kam_setup_b_user else ""
		var b_pass := _kam_setup_b_pass.text if _kam_setup_b_pass else ""
		if _is_web_guest_mode() and not accounts.is_logged_in():
			if b_user.is_empty():
				b_user = "訪客B"
			player_b = b_user
		else:
			if b_user.is_empty() or b_pass.is_empty():
				_kam_setup_error.text = "請輸入乙方帳號與密碼"
				return
			var a_user := str(accounts.current_player["username"])
			if b_user.to_lower() == a_user.to_lower():
				_kam_setup_error.text = "乙方不可與自己相同"
				return
			if not accounts.try_verify_credentials(b_user, b_pass):
				_kam_setup_error.text = "乙方帳號或密碼錯誤"
				return
			if accounts.try_get_rating(b_user) == null:
				_kam_setup_error.text = "乙方帳號或密碼錯誤"
				return
			player_b = b_user
	else:
		var diff_id: int = _kam_setup_diff.get_selected_id() if _kam_setup_diff and _kam_setup_diff.item_count > 0 else 1
		match diff_id:
			0:
				level = MangqiKamSession.AiLevel.EASY
			1:
				level = MangqiKamSession.AiLevel.MID
			2:
				level = MangqiKamSession.AiLevel.HARD
			_:
				level = MangqiKamSession.AiLevel.MID
	_kam_setup_panel.visible = false
	_open_kam_match(match_mode, level, player_b)


func _open_kam_match(match_mode: MangqiKamSession.Mode, level: MangqiKamSession.AiLevel, player_b: String = "") -> void:
	_leaderboard_panel.visible = false
	_settings_panel.visible = false
	if _setup_panel:
		_setup_panel.visible = false
	if _character_select_panel:
		_character_select_panel.visible = false
	if _mode_select_panel:
		_mode_select_panel.visible = false
	if _four_setup_panel:
		_four_setup_panel.visible = false
	if _four_cast_panel:
		_four_cast_panel.visible = false
	if _stack_setup_panel:
		_stack_setup_panel.visible = false
	if _kam_setup_panel:
		_kam_setup_panel.visible = false
	_home_root.visible = false
	_match_host.visible = true
	if _match_ui != null:
		_match_ui.visible = false
	if _four_match_ui != null:
		_four_match_ui.visible = false
	if _stack_match_ui != null:
		_stack_match_ui.visible = false
	if _kam_match_ui == null:
		_kam_match_ui = _KamMainUiScript.new()
		_kam_match_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_match_host.add_child(_kam_match_ui)
		if _kam_match_ui.has_signal("match_settled"):
			_kam_match_ui.match_settled.connect(_on_match_settled)
		# 2026-11-21: 冚棋「返回」在選項內。不要注入右上「回主頁」以免蓋住右側頭像圈。
		if _kam_match_ui.has_signal("request_home") and not _kam_match_ui.has_meta("home_signal_connected"):
			_kam_match_ui.set_meta("home_signal_connected", true)
			_kam_match_ui.request_home.connect(func() -> void:
				_on_match_request_home(_kam_match_ui)
			)
	else:
		_kam_match_ui.visible = true
	if _kam_match_ui.has_method("configure_accounts"):
		_kam_match_ui.configure_accounts(accounts, player_b)
	# Display-only busts; do not call configure_character (that would wire skills).
	if _kam_match_ui.has_method("configure_display_characters"):
		_kam_match_ui.configure_display_characters(selected_character_id, selected_character_b_id)
	if _kam_match_ui.has_method("start_configured_match"):
		_kam_match_ui.start_configured_match(match_mode, level, player_b)


func _inject_kam_back_button() -> void:
	# 2026-11-21: 冚棋 HUD 改經典雙欄，「返回」在選項內。不要再注入右上「回主頁」。
	return
	if _kam_match_ui == null:
		return
	if _kam_match_ui.has_meta("home_back_injected"):
		return
	_kam_match_ui.set_meta("home_back_injected", true)
	var back := Button.new()
	back.text = "回主頁"
	back.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	back.offset_left = -110
	back.offset_top = 8
	back.offset_right = -16
	back.offset_bottom = 40
	back.pressed.connect(func() -> void:
		if _kam_match_ui:
			_kam_match_ui.visible = false
		_show_home()
	)
	_kam_match_ui.add_child(back)
	MangqiArtTheme.apply_outline_button(back, false)

