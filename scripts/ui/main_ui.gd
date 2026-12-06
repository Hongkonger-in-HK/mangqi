## Match UI: classic Gemini-4 HUD + Elo settle + chase/draw + end overlays.
extends Control

signal match_settled(new_rating)
signal request_home
signal tournament_closed

var session: MangqiMatchSession
var accounts: MangqiAccountService = null  # injected by home
var player_b_username: String = ""  # required for PvP black account

var _status: Label
var _turn: Label
var _result = null  # removed from slim HUD
var _chase_label = null  # folded into turn when >0
## Chosen before the board (home setup). Locked for this visit; 新對局 reuses them.
var _locked_level: MangqiMatchSession.AiLevel = MangqiMatchSession.AiLevel.HARD
var _locked_mode: MangqiMatchSession.Mode = MangqiMatchSession.Mode.PVAI
var _board_color_row = null  # color presets removed from match HUD
var _ai_timer: Timer
var _board: MangqiBoard2DView
var _captured = null  # classic uses side trays; kept so older callers stay safe
var _overlay: MangqiEndOverlay
var _selected: Vector2i = Vector2i(-1, -1)
var _status_flash_tween = null
var _settlement_applied: bool = false
var _rating_chip = null  # Elo chip removed from match HUD
var _draw_btn: Button
var _draw_dialog: Control
var _draw_dialog_label: Label
var _pvp_login_dialog: Control
var _pvp_user: LineEdit
var _pvp_pass: LineEdit
var _pvp_error: Label
var _pending_pvp_level: MangqiMatchSession.AiLevel = MangqiMatchSession.AiLevel.HARD
var _pending_character_id: int = MangqiCornerCast.DEFAULT_ID
var _pending_character_b_id: int = -1
var _skill_btn: Button  # alias of left skill (compat)
var _undo_btn: Button  # unused in classic HUD; kept for compat
var _cast_chip: Label = null  # replaced by avatars + bottom skills
var _warn_bar: PanelContainer
var _warn_label: Label
var _warn_timer: Timer
const WARN_SHOW_SECONDS := 5.0

var _bg: ColorRect
var _bg_art: TextureRect
var _resign_btn: Button
var _options_btn: Button
var _clock_label: Label
var _clock_timer: Timer
var _clock_running: bool = false
var tournament_match: bool = false

var _tournament_opp_ids: PackedStringArray = PackedStringArray()


func configure_tournament_opponents(ids: PackedStringArray) -> void:
	_tournament_opp_ids = ids.duplicate()


func _tournament_opp_at(index: int) -> String:
	if index >= 0 and index < _tournament_opp_ids.size():
		return str(_tournament_opp_ids[index])
	return ""


func _apply_tournament_avatar(bust: TextureRect, frame: Panel, oid: String) -> void:
	var tex: Texture2D = MangqiClassicHudChrome.load_circular_tournament_bust(oid, 512)
	var has := tex != null
	if frame:
		var ring := frame.get_node_or_null("ring") as TextureRect
		if has:
			frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
			if ring:
				ring.visible = true
		else:
			frame.add_theme_stylebox_override("panel", MangqiClassicHudChrome.avatar_frame_style(true))
			if ring:
				ring.visible = false
	if bust == null:
		return
	bust.texture = tex
	bust.visible = has

var _resign_confirm: MangqiResignConfirmDialog
var _return_confirm: MangqiResignConfirmDialog
var _tour_hud: Label
var _ui_paused: bool = false
var _clock_paused_by_dialog: bool = false
var _clock_start_msec: int = 0
var _clock_frozen_sec: int = 0
var _avatar_left: TextureRect
var _avatar_right: TextureRect
var _avatar_left_frame: Panel
var _avatar_right_frame: Panel
var _name_left: Label
var _name_right: Label
var _action_left: Control
var _action_right: Control
var _tray_left
var _tray_right
var _skill_btn_left: Button
var _skill_btn_right: Button
var _options_layer: Control
var _options_catcher: Control
var _options_panel: PanelContainer
var _music_btn: CheckButton
var _sfx_btn: CheckButton
var _fullscreen_btn: CheckButton
var _rules_btn: Button
var _return_btn: Button
var _rules_layer: Control
var _side_left: Control
var _side_right: Control
var _hud_hbox: HBoxContainer
var _top_row: HBoxContainer
var _skill_row: HBoxContainer
var _skill_bar: PanelContainer
var _plate_left: Panel
var _plate_right: Panel
var _action_left_label: Label
var _action_right_label: Label

const _RANK_ORDER: Array = [
	MangqiPiece.Type.GENERAL,
	MangqiPiece.Type.CHARIOT,
	MangqiPiece.Type.HORSE,
	MangqiPiece.Type.CANNON,
	MangqiPiece.Type.ADVISOR,
	MangqiPiece.Type.ELEPHANT,
	MangqiPiece.Type.SOLDIER,
]
const _ROSTER_COUNTS := {
	MangqiPiece.Type.GENERAL: 1,
	MangqiPiece.Type.CHARIOT: 2,
	MangqiPiece.Type.HORSE: 2,
	MangqiPiece.Type.CANNON: 2,
	MangqiPiece.Type.ADVISOR: 2,
	MangqiPiece.Type.ELEPHANT: 2,
	MangqiPiece.Type.SOLDIER: 5,
}

func _ready() -> void:
	MangqiArtTheme.ensure_ui_font()
	session = MangqiMatchSession.new()
	_build_ui()
	_start_new(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVAI)

func configure_accounts(svc: MangqiAccountService, pvp_black_user: String = "") -> void:
	accounts = svc
	if pvp_black_user != "":
		player_b_username = pvp_black_user
	# Re-bind ratings if a fresh match was auto-started before accounts were injected.
	if session != null and session.has_started and session.rules.plies_played == 0 and not session.is_finished():
		_apply_player_names_and_ratings()
	else:
		_update_rating_chip()

func configure_character(id: int, id_b: int = -1) -> void:
	_pending_character_id = id if MangqiCornerCast.is_valid_id(id) else MangqiCornerCast.DEFAULT_ID
	if MangqiMatchSession.pvp_seats_have_distinct_characters(_pending_character_id, id_b):
		_pending_character_b_id = id_b
	else:
		_pending_character_b_id = -1
	_apply_pending_characters()
	_refresh_skill_ui()
	_refresh_seat_chrome()

func _apply_pending_characters() -> void:
	if session == null:
		return
	session.set_character(_pending_character_id)
	session.set_character_b(_pending_character_b_id)

func start_configured_match(level: MangqiMatchSession.AiLevel, match_mode: MangqiMatchSession.Mode, pvp_black_user: String = "") -> void:
	if pvp_black_user != "":
		player_b_username = pvp_black_user
	if match_mode == MangqiMatchSession.Mode.PVP and player_b_username.strip_edges().is_empty():
		_pending_pvp_level = level
		_show_pvp_login_dialog()
		return
	_start_new(level, match_mode)

func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	MangqiClassicHudChrome.ensure_audio_buses()
	var audio_prefs: Dictionary = MangqiClassicHudChrome.load_audio_prefs()
	MangqiClassicHudChrome.apply_audio_prefs(bool(audio_prefs["music"]), bool(audio_prefs["sfx"]))

	_bg = ColorRect.new()
	_bg.color = MangqiClassicHudChrome.BG_WARM
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_bg_art = TextureRect.new()
	_bg_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_art.texture = MangqiClassicHudChrome.load_background_art()
	_bg_art.visible = _bg_art.texture != null
	add_child(_bg_art)

	_plate_left = Panel.new()
	_plate_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate_left.visible = false
	add_child(_plate_left)
	_plate_right = Panel.new()
	_plate_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate_right.visible = false
	add_child(_plate_right)

	var root := HBoxContainer.new()
	_hud_hbox = root
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 8)
	root.offset_left = 10
	root.offset_top = 8
	root.offset_right = -10
	root.offset_bottom = -8
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_side_left = _make_side_column(true)
	root.add_child(_side_left)

	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 2)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var top := HBoxContainer.new()
	_top_row = top
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 12)
	center.add_child(top)

	_resign_btn = Button.new()
	_resign_btn.text = "認輸"
	_resign_btn.custom_minimum_size = Vector2(148, 56)
	_resign_btn.pressed.connect(_on_resign)
	top.add_child(_resign_btn)

	_draw_btn = Button.new()
	_draw_btn.text = "求和"
	_draw_btn.custom_minimum_size = Vector2(148, 56)
	_draw_btn.pressed.connect(_on_offer_draw)
	_draw_btn.disabled = true
	top.add_child(_draw_btn)

	_options_btn = Button.new()
	_options_btn.text = "選項"
	_options_btn.custom_minimum_size = Vector2(148, 56)
	_options_btn.pressed.connect(_on_options_pressed)
	top.add_child(_options_btn)

	_clock_label = Label.new()
	_clock_label.text = "00:00"
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(_clock_label)

	_tour_hud = Label.new()
	_tour_hud.visible = false
	MangqiUx16Ui.apply_tour_hud_label(_tour_hud)
	center.add_child(_tour_hud)

	_status = Label.new()
	_clear_status()
	_status.clip_text = true
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_status.offset_top = 110
	_status.offset_bottom = 140
	_status.z_index = 30
	# Keep status as an overlay so it does not open a gap between the clock and the board.
	add_child(_status)

	# Kept for compatibility with older screenshot / debug scripts; not shown.
	_turn = Label.new()
	_turn.visible = false
	_turn.add_theme_font_size_override("font_size", 14)
	center.add_child(_turn)

	_warn_bar = PanelContainer.new()
	_warn_bar.visible = false
	_warn_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warn_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var warn_style := StyleBoxFlat.new()
	warn_style.bg_color = Color(0.62, 0.12, 0.09, 0.98)
	warn_style.content_margin_left = 14
	warn_style.content_margin_right = 14
	warn_style.content_margin_top = 6
	warn_style.content_margin_bottom = 6
	warn_style.corner_radius_top_left = 4
	warn_style.corner_radius_top_right = 4
	warn_style.corner_radius_bottom_left = 4
	warn_style.corner_radius_bottom_right = 4
	_warn_bar.add_theme_stylebox_override("panel", warn_style)
	_warn_label = Label.new()
	_warn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warn_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_warn_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warn_label.add_theme_font_size_override("font_size", 26)
	_warn_label.add_theme_color_override("font_color", Color(0.99, 0.96, 0.90))
	_warn_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_warn_bar.add_child(_warn_label)
	center.add_child(_warn_bar)

	_board = MangqiBoard2DView.new()
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.custom_minimum_size = Vector2(640, 320)
	_board.cell_clicked.connect(_on_cell)
	center.add_child(_board)

	_skill_bar = PanelContainer.new()
	_skill_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_skill_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_skill_bar)

	var skill_row := HBoxContainer.new()
	_skill_row = skill_row
	skill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	skill_row.add_theme_constant_override("separation", 20)
	_skill_bar.add_child(skill_row)

	_skill_btn_left = Button.new()
	_skill_btn_left.custom_minimum_size = Vector2(268, 56)
	_skill_btn_left.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skill_btn_left.clip_text = false
	_skill_btn_left.pressed.connect(func() -> void: _on_seat_skill_pressed(true))
	skill_row.add_child(_skill_btn_left)

	_skill_btn_right = Button.new()
	_skill_btn_right.custom_minimum_size = Vector2(268, 56)
	_skill_btn_right.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skill_btn_right.clip_text = false
	_skill_btn_right.pressed.connect(func() -> void: _on_seat_skill_pressed(false))
	skill_row.add_child(_skill_btn_right)

	_skill_btn = _skill_btn_left
	_undo_btn = Button.new()
	_undo_btn.visible = false

	_side_right = _make_side_column(false)
	root.add_child(_side_right)

	_ai_timer = Timer.new()
	_ai_timer.one_shot = true
	_ai_timer.wait_time = 0.35
	_ai_timer.timeout.connect(_do_ai_move)
	add_child(_ai_timer)

	_warn_timer = Timer.new()
	_warn_timer.one_shot = true
	_warn_timer.wait_time = WARN_SHOW_SECONDS
	_warn_timer.timeout.connect(_hide_warn_banner)
	add_child(_warn_timer)

	_clock_timer = Timer.new()
	_clock_timer.one_shot = false
	_clock_timer.wait_time = 0.2
	_clock_timer.timeout.connect(_refresh_clock_label)
	add_child(_clock_timer)

	_overlay = MangqiEndOverlay.new()
	_overlay.rematch_requested.connect(_on_new_game)
	_overlay.closed.connect(_on_end_overlay_closed)
	add_child(_overlay)
	_resign_confirm = MangqiResignConfirmDialog.new()
	_resign_confirm.confirmed.connect(_on_resign_confirmed)
	_resign_confirm.cancelled.connect(_on_confirm_cancelled)
	add_child(_resign_confirm)
	_return_confirm = MangqiResignConfirmDialog.new()
	_return_confirm.confirmed.connect(_on_return_confirmed)
	_return_confirm.cancelled.connect(_on_confirm_cancelled)
	add_child(_return_confirm)

	_build_draw_dialog()
	_build_pvp_login_dialog()
	_build_options_layer()
	_build_rules_layer()
	_style_match_chrome()
	_action_left = _make_action_badge(true)
	_action_right = _make_action_badge(false)
	add_child(_action_left)
	add_child(_action_right)
	_apply_classic_hud_metrics()
	call_deferred("_place_action_badges")


func _make_side_column(is_left: bool) -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(280, 0)
	col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var frame := Panel.new()
	frame.custom_minimum_size = Vector2(148, 148)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var ring := TextureRect.new()
	ring.name = "ring"
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.texture = MangqiClassicHudChrome.avatar_ring_texture(is_left, 512)
	frame.add_child(ring)
	var bust := TextureRect.new()
	bust.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bust.offset_left = 12
	bust.offset_top = 12
	bust.offset_right = -12
	bust.offset_bottom = -12
	bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(bust)

	head.add_child(frame)
	if is_left:
		_avatar_left_frame = frame
		_avatar_left = bust
	else:
		_avatar_right_frame = frame
		_avatar_right = bust
	col.add_child(head)

	var name_lbl := Label.new()
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(name_lbl)
	if is_left:
		_name_left = name_lbl
	else:
		_name_right = name_lbl

	var tray = load("res://scripts/ui/classic_captured_tray.gd").new()
	tray.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tray.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	col.add_child(tray)
	if is_left:
		_tray_left = tray
		_name_left.text = "—"
	else:
		_tray_right = tray
		_name_right.text = "—"
	return col


func _hud_scale() -> float:
	return MangqiClassicHudChrome.hud_scale(size)


func _make_action_badge(is_left: bool) -> Control:
	var wrap := Control.new()
	wrap.visible = false
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.z_index = 25
	wrap.custom_minimum_size = Vector2(163, 163)
	var art := TextureRect.new()
	art.name = "art"
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Programmatic circle (red/black after 分色, neutral before). Do not use the gold PNG,
	# which hid the 「行動」label; leave Gemini-hud-btn-action.png on disk untouched.
	art.texture = MangqiClassicHudChrome.action_circle_texture(512, -1)
	wrap.add_child(art)
	var al := Label.new()
	al.name = "label"
	al.text = "行動"
	al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	al.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	al.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	al.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MangqiClassicHudChrome.apply_sticker_label(
		al,
		MangqiClassicHudChrome.action_label_fill(-1),
		MangqiClassicHudChrome.TEXT_OUTLINE,
		MangqiClassicHudChrome.SZ_ACTION_FONT,
		MangqiClassicHudChrome.SZ_ACTION_OUTLINE
	)
	wrap.add_child(al)
	if is_left:
		_action_left_label = al
	else:
		_action_right_label = al
	return wrap


func _apply_classic_hud_metrics() -> void:
	var s: float = _hud_scale()
	if s <= 0.0:
		s = 1.0
	var C = MangqiClassicHudChrome
	var bw: int = maxi(3, int(round(float(C.SZ_PILL_BORDER) * s)))
	var top_sz: Vector2 = C.SZ_TOP_BTN * s
	var top_font: int = maxi(22, int(round(float(C.SZ_TOP_BTN_FONT) * s)))
	var top_ol: int = maxi(4, int(round(float(C.SZ_TOP_BTN_OUTLINE) * s)))
	var top_r: int = int(round(top_sz.y * 0.5))
	if _top_row:
		_top_row.add_theme_constant_override("separation", maxi(10, int(round(float(C.SZ_TOP_SEP) * s))))
	if _resign_btn:
		_resign_btn.custom_minimum_size = top_sz
		_style_chrome_button(_resign_btn, C.BTN_ART_RESIGN, C.BTN_RESIGN, top_r, top_font, bw, top_ol, true)
	if _draw_btn:
		_draw_btn.custom_minimum_size = top_sz
		_style_chrome_button(_draw_btn, C.BTN_ART_DRAW, C.BTN_DRAW, top_r, top_font, bw, top_ol, true)
	if _options_btn:
		_options_btn.custom_minimum_size = top_sz
		_style_chrome_button(_options_btn, C.BTN_ART_OPTIONS, C.BTN_OPTIONS, top_r, top_font, bw, top_ol, true)
	if _clock_label:
		C.apply_sticker_label(
			_clock_label,
			C.TEXT_FILL_WHITE,
			C.TEXT_OUTLINE,
			maxi(28, int(round(float(C.SZ_CLOCK_FONT) * s))),
			maxi(5, int(round(float(C.SZ_CLOCK_OUTLINE) * s)))
		)
	if _status:
		_status.add_theme_font_size_override("font_size", maxi(13, int(round(15.0 * s))))
		_status.add_theme_color_override("font_color", C.TEXT_DARK)
		C.apply_ui_font(_status)
	var av: int = maxi(96, int(round(float(C.SZ_AVATAR) * s)))
	var inset: int = maxi(10, int(round(float(C.SZ_AVATAR_INSET) * s)))
	for frame in [_avatar_left_frame, _avatar_right_frame]:
		if frame == null:
			continue
		frame.custom_minimum_size = Vector2(av, av)
		var bust := _avatar_left if frame == _avatar_left_frame else _avatar_right
		if bust:
			bust.offset_left = inset
			bust.offset_top = inset
			bust.offset_right = -inset
			bust.offset_bottom = -inset
	var name_font: int = maxi(24, int(round(float(C.SZ_NAME_FONT) * s)))
	var name_ol: int = maxi(5, int(round(float(C.SZ_NAME_OUTLINE) * s)))
	for nl in [_name_left, _name_right]:
		C.apply_sticker_label(nl, C.TEXT_FILL_WHITE, C.TEXT_OUTLINE, name_font, name_ol)
	var side_w: float = maxf(float(av + 16), float(C.SZ_SIDE) * s)
	if _side_left:
		_side_left.custom_minimum_size = Vector2(side_w, 0)
	if _side_right:
		_side_right.custom_minimum_size = Vector2(side_w, 0)
	if _skill_bar:
		# The Gemini tray plate is a single well; the in-game bar holds two skill pills,
		# so keep the wide shallow gold-brown slot instead of stretching that plate.
		# v6 padding is sized so the flatter pills sit snug in the well like the draft.
		_skill_bar.add_theme_stylebox_override("panel", C.skill_bar_style(s))
	if _skill_row:
		_skill_row.add_theme_constant_override("separation", maxi(12, int(round(float(C.SZ_SKILL_SEP) * s))))
	_style_skill_buttons()
	var act: int = maxi(88, int(round(float(C.SZ_ACTION) * s)))
	var act_font: int = maxi(22, int(round(float(C.SZ_ACTION_FONT) * s)))
	var act_ol: int = maxi(4, int(round(float(C.SZ_ACTION_OUTLINE) * s)))
	for badge in [_action_left, _action_right]:
		if badge == null:
			continue
		badge.custom_minimum_size = Vector2(act, act)
		badge.size = Vector2(act, act)
	_style_action_badges(act_font, act_ol)
	if _plate_left:
		_plate_left.add_theme_stylebox_override("panel", C.cream_plate_style(s))
	if _plate_right:
		_plate_right.add_theme_stylebox_override("panel", C.cream_plate_style(s))
	if _options_panel:
		# Keep the options layer readable next to the larger 選項 button.
		for child in _options_panel.find_children("*", "BaseButton", true, false):
			if child is Button:
				(child as Button).add_theme_font_size_override("font_size", maxi(16, int(round(22.0 * s))))
				C.apply_ui_font(child)
	_place_action_badges()


func _style_chrome_button(btn: Button, art_path: String, fallback_bg: Color, radius: int, font_size: int, border_w: int, font_outline_w: int, hide_baked_text: bool, scale: float = 1.0) -> void:
	if btn == null:
		return
	var C = MangqiClassicHudChrome
	var tex: Texture2D = C.load_chrome_texture(art_path)
	if tex:
		C.apply_art_button(btn, tex, hide_baked_text, font_size, font_outline_w, C.TEXT_FILL_WHITE, C.TEXT_OUTLINE, scale)
	else:
		C.apply_color_button(
			btn, fallback_bg, C.TEXT_FILL_WHITE, radius, font_size,
			C.BTN_BROWN_LINE, border_w, C.TEXT_OUTLINE, font_outline_w
		)
		if not hide_baked_text:
			C.apply_display_font(btn)


func _style_skill_buttons() -> void:
	var s: float = _hud_scale()
	var C = MangqiClassicHudChrome
	var sz: Vector2 = C.SZ_SKILL * s
	var font: int = maxi(18, int(round(float(C.SZ_SKILL_FONT) * s)))
	var ol: int = maxi(4, int(round(float(C.SZ_SKILL_OUTLINE) * s)))
	var bw: int = maxi(3, int(round(float(C.SZ_SKILL_BORDER) * s)))
	var r: int = int(round(sz.y * 0.5))
	var spacing: int = int(round(float(C.SZ_SKILL_GLYPH_SPACING) * s))
	var skill_font: Font = C.skill_label_font(spacing)
	if _skill_btn_left:
		_skill_btn_left.custom_minimum_size = sz
		_skill_btn_left.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_skill_btn_left.clip_text = false
		_style_chrome_button(_skill_btn_left, C.SKILL_ART_ORANGE, C.BTN_SKILL_LEFT, r, font, bw, ol, false, s)
		if skill_font != null:
			_skill_btn_left.add_theme_font_override("font", skill_font)
	if _skill_btn_right:
		_skill_btn_right.custom_minimum_size = sz
		_skill_btn_right.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_skill_btn_right.clip_text = false
		_style_chrome_button(_skill_btn_right, C.SKILL_ART_PURPLE, C.BTN_SKILL_RIGHT, r, font, bw, ol, false, s)
		if skill_font != null:
			_skill_btn_right.add_theme_font_override("font", skill_font)


func _action_color_for_side(is_left: bool) -> int:
	if session == null or not session.colors_assigned():
		return -1
	return _left_color() if is_left else _right_color()


func _style_action_badges(act_font: int = -1, act_ol: int = -1) -> void:
	var s: float = _hud_scale()
	if act_font < 0:
		act_font = maxi(22, int(round(float(MangqiClassicHudChrome.SZ_ACTION_FONT) * s)))
	if act_ol < 0:
		act_ol = maxi(4, int(round(float(MangqiClassicHudChrome.SZ_ACTION_OUTLINE) * s)))
	MangqiClassicHudChrome.apply_action_badge_look(_action_left, _action_color_for_side(true), act_font, act_ol)
	MangqiClassicHudChrome.apply_action_badge_look(_action_right, _action_color_for_side(false), act_font, act_ol)


func _place_action_badges() -> void:
	var s: float = _hud_scale()
	var act: float = maxf(88.0, float(MangqiClassicHudChrome.SZ_ACTION) * s)
	var gap: float = maxf(6.0, float(MangqiClassicHudChrome.SZ_ACTION_GAP) * s)
	_place_one_action(_action_left, _plate_left, _avatar_left_frame, act, gap, true)
	_place_one_action(_action_right, _plate_right, _avatar_right_frame, act, gap, false)


func _place_one_action(badge: Control, plate: Panel, frame: Panel, act: float, gap: float, is_left: bool) -> void:
	if badge == null or frame == null or not is_inside_tree():
		return
	var fr: Rect2 = frame.get_global_rect()
	if fr.size.x < 8.0:
		return
	var pos: Vector2
	if is_left:
		pos = Vector2(fr.position.x + fr.size.x + gap, fr.position.y + (fr.size.y - act) * 0.5)
	else:
		pos = Vector2(fr.position.x - gap - act, fr.position.y + (fr.size.y - act) * 0.5)
	var local: Vector2 = pos - global_position
	badge.position = local
	badge.size = Vector2(act, act)
	if plate:
		# Locked Gemini-4 art floats the avatar and action badge on the scenery; no cream plate.
		plate.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_inside_tree() and _resign_btn != null:
		_apply_classic_hud_metrics()


func _style_match_chrome() -> void:
	# Dialogs keep Style C outlines; top / skill pills use classic colors already applied.
	_style_buttons_under(_draw_dialog)
	_style_buttons_under(_pvp_login_dialog)
	_style_buttons_under(_rules_layer)

func _style_buttons_under(node: Node) -> void:
	if node == null:
		return
	if node is Button and not (node is CheckButton):
		var primary: bool = str(node.text) in ["新對局", "確認並開局", "同意", "關閉"]
		MangqiArtTheme.apply_outline_button(node, primary)
	for c in node.get_children():
		_style_buttons_under(c)

func _build_options_layer() -> void:
	_options_layer = Control.new()
	_options_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_options_layer.visible = false
	_options_layer.z_index = 80
	_options_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_options_layer)

	_options_catcher = ColorRect.new()
	_options_catcher.color = Color(0, 0, 0, 0)
	_options_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_options_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_options_catcher.gui_input.connect(_on_options_catcher_input)
	_options_layer.add_child(_options_catcher)

	_options_panel = PanelContainer.new()
	_options_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_options_panel.custom_minimum_size = Vector2(176, 0)
	_options_panel.add_theme_stylebox_override("panel", MangqiClassicHudChrome.cream_panel_style())
	_options_layer.add_child(_options_panel)

	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 2)
	_options_panel.add_child(ov)

	_music_btn = CheckButton.new()
	_music_btn.text = "音樂開關"
	_music_btn.focus_mode = Control.FOCUS_NONE
	_music_btn.toggled.connect(_on_music_toggled)
	MangqiClassicHudChrome.apply_menu_item(_music_btn)
	ov.add_child(_music_btn)

	_sfx_btn = CheckButton.new()
	_sfx_btn.text = "音效開關"
	_sfx_btn.focus_mode = Control.FOCUS_NONE
	_sfx_btn.toggled.connect(_on_sfx_toggled)
	MangqiClassicHudChrome.apply_menu_item(_sfx_btn)
	ov.add_child(_sfx_btn)

	_rules_btn = Button.new()
	_rules_btn.text = "規則"
	_rules_btn.focus_mode = Control.FOCUS_NONE
	_rules_btn.flat = true
	_rules_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_rules_btn.pressed.connect(_on_rules_pressed)
	MangqiClassicHudChrome.apply_menu_item(_rules_btn)
	ov.add_child(_rules_btn)

	_fullscreen_btn = CheckButton.new()
	_fullscreen_btn.text = "全螢幕"
	_fullscreen_btn.focus_mode = Control.FOCUS_NONE
	_fullscreen_btn.toggled.connect(_on_fullscreen_toggled)
	MangqiClassicHudChrome.apply_menu_item(_fullscreen_btn)
	ov.add_child(_fullscreen_btn)

	_return_btn = Button.new()
	_return_btn.text = "返回"
	_return_btn.focus_mode = Control.FOCUS_NONE
	_return_btn.flat = true
	_return_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_return_btn.pressed.connect(_on_options_return)
	MangqiClassicHudChrome.apply_menu_item(_return_btn)
	ov.add_child(_return_btn)

func _build_rules_layer() -> void:
	_rules_layer = Control.new()
	_rules_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rules_layer.visible = false
	_rules_layer.z_index = 85
	add_child(_rules_layer)

	var dim := ColorRect.new()
	dim.color = Color(0.15, 0.08, 0.04, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_close_rules()
	)
	_rules_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rules_layer.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(520, 0)
	card.add_theme_stylebox_override("panel", MangqiClassicHudChrome.cream_panel_style())
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var hdr := Label.new()
	hdr.text = "規則"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 24)
	hdr.add_theme_color_override("font_color", MangqiClassicHudChrome.TEXT_NAME)
	MangqiClassicHudChrome.apply_ui_font(hdr)
	v.add_child(hdr)

	var body := Label.new()
	body.text = MangqiClassicHudChrome.rules_summary()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 16)
	body.add_theme_color_override("font_color", MangqiClassicHudChrome.TEXT_DARK)
	MangqiClassicHudChrome.apply_ui_font(body)
	v.add_child(body)

	var close := Button.new()
	close.text = "關閉"
	close.custom_minimum_size = Vector2(120, 40)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(_close_rules)
	v.add_child(close)

func _build_draw_dialog() -> void:
	_draw_dialog = Control.new()
	_draw_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_draw_dialog.visible = false
	_draw_dialog.z_index = 90
	add_child(_draw_dialog)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_draw_dialog.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_draw_dialog.add_child(center)

	var card := PanelContainer.new()
	var st: StyleBoxFlat = MangqiArtTheme.panel_style(true)
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size = Vector2(320, 160)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	_draw_dialog_label = Label.new()
	_draw_dialog_label.text = "對方提議求和"
	_draw_dialog_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_draw_dialog_label.add_theme_font_size_override("font_size", 26)
	_draw_dialog_label.add_theme_color_override("font_color", Color(0.45, 0.08, 0.06))
	v.add_child(_draw_dialog_label)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)

	var accept := Button.new()
	accept.text = "同意"
	accept.custom_minimum_size = Vector2(100, 40)
	accept.pressed.connect(_on_accept_draw)
	row.add_child(accept)

	var reject := Button.new()
	reject.text = "拒絕"
	reject.custom_minimum_size = Vector2(100, 40)
	reject.pressed.connect(_on_reject_draw)
	row.add_child(reject)

func _build_pvp_login_dialog() -> void:
	_pvp_login_dialog = Control.new()
	_pvp_login_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pvp_login_dialog.visible = false
	_pvp_login_dialog.z_index = 95
	add_child(_pvp_login_dialog)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pvp_login_dialog.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pvp_login_dialog.add_child(center)

	var card := PanelContainer.new()
	var st: StyleBoxFlat = MangqiArtTheme.panel_style(true)
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size = Vector2(360, 260)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var hdr := Label.new()
	hdr.text = "乙方／玩家2 登入"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 22)
	hdr.add_theme_color_override("font_color", MangqiArtTheme.ACCENT)
	v.add_child(hdr)

	var hint := Label.new()
	hint.text = "本地雙人須雙方真實帳號（勿用預設「對手」）"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", MangqiArtTheme.TEXT_MUTED)
	hint.add_theme_font_size_override("font_size", 13)
	v.add_child(hint)

	_pvp_user = LineEdit.new()
	_pvp_user.placeholder_text = "乙方帳號"
	_pvp_user.custom_minimum_size = Vector2(0, 36)
	v.add_child(_pvp_user)

	_pvp_pass = LineEdit.new()
	_pvp_pass.placeholder_text = "乙方密碼"
	_pvp_pass.secret = true
	_pvp_pass.custom_minimum_size = Vector2(0, 36)
	v.add_child(_pvp_pass)

	_pvp_error = Label.new()
	_pvp_error.text = ""
	_pvp_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pvp_error.add_theme_color_override("font_color", MangqiArtTheme.WARN)
	v.add_child(_pvp_error)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)

	var ok_btn := Button.new()
	ok_btn.text = "確認並開局"
	ok_btn.custom_minimum_size = Vector2(120, 40)
	ok_btn.pressed.connect(_on_pvp_login_confirm)
	row.add_child(ok_btn)

	var cancel := Button.new()
	cancel.text = "取消"
	cancel.custom_minimum_size = Vector2(100, 40)
	cancel.pressed.connect(func() -> void:
		_pvp_login_dialog.visible = false
	)
	row.add_child(cancel)


func _current_player_rating() -> int:
	if accounts != null and accounts.is_logged_in():
		return int(accounts.current_player["rating"])
	return 0

func _hidden_unlocked_for_current() -> bool:
	return MangqiMatchSession.is_hidden_unlocked(_current_player_rating())

func _on_new_game() -> void:
	## Reuse the opponent type and difficulty locked when this board was entered. No menus.
	## Classic 新對局 must not rebuild the whole UI (calls _start_new only).
	if tournament_match:
		return
	var level: MangqiMatchSession.AiLevel = _locked_level
	var match_mode: MangqiMatchSession.Mode = _locked_mode
	# Hidden 暫免積分解鎖（is_hidden_unlocked 一律 true）。
	if match_mode == MangqiMatchSession.Mode.PVP and player_b_username.strip_edges().is_empty():
		_pending_pvp_level = level
		_show_pvp_login_dialog()
		return
	_start_new(level, match_mode)

func _show_pvp_login_dialog() -> void:
	_pvp_error.text = ""
	_pvp_user.text = player_b_username
	_pvp_pass.text = ""
	_pvp_login_dialog.visible = true
	_pvp_login_dialog.move_to_front()

func _on_pvp_login_confirm() -> void:
	if accounts == null or not accounts.is_logged_in():
		_pvp_error.text = "請先登入"
		return
	var b_user := _pvp_user.text.strip_edges()
	var b_pass := _pvp_pass.text
	if b_user.is_empty() or b_pass.is_empty():
		_pvp_error.text = "請輸入乙方帳號與密碼"
		return
	var a_user := str(accounts.current_player["username"])
	if b_user.to_lower() == a_user.to_lower():
		_pvp_error.text = "乙方不可與自己相同"
		return
	if not accounts.try_verify_credentials(b_user, b_pass):
		_pvp_error.text = "乙方帳號或密碼錯誤"
		return
	if accounts.try_get_rating(b_user) == null:
		_pvp_error.text = "乙方帳號或密碼錯誤"
		return
	player_b_username = b_user
	_pvp_login_dialog.visible = false
	_start_new(_pending_pvp_level, MangqiMatchSession.Mode.PVP)

func _start_new(level: MangqiMatchSession.AiLevel, match_mode: MangqiMatchSession.Mode) -> void:
	if match_mode == MangqiMatchSession.Mode.PVP and player_b_username.strip_edges().is_empty():
		_pending_pvp_level = level
		_show_pvp_login_dialog()
		return
	_selected = Vector2i(-1, -1)
	_settlement_applied = false
	_locked_level = level
	_locked_mode = match_mode
	_apply_pending_characters()
	session.start_match(level, match_mode)
	_apply_player_names_and_ratings()
	_refresh_skill_ui()
	if _result:
		_result.text = ""
	_status.modulate = Color.WHITE
	_draw_dialog.visible = false
	_close_options()
	_close_rules()
	_clear_status()
	if _overlay:
		_overlay.visible = false
	_start_clock()
	_refresh()

func _apply_player_names_and_ratings() -> void:
	var rating := MangqiEloCalculator.STARTING_RATING
	var uname := "你"
	if accounts != null and accounts.is_logged_in():
		rating = int(accounts.current_player["rating"])
		uname = str(accounts.current_player["username"])
	session.human_display_name = uname
	session.player_a_username = uname if accounts != null and accounts.is_logged_in() else ""
	session.red_display_name = uname
	session.black_display_name = "對手"
	session.player_b_username = ""
	session.red_rating = rating
	if session.mode == MangqiMatchSession.Mode.PVP:
		var black_r := MangqiEloCalculator.STARTING_RATING
		if player_b_username != "" and accounts != null:
			var br = accounts.try_get_rating(player_b_username)
			if br != null:
				black_r = int(br)
				session.black_display_name = player_b_username
				session.player_b_username = player_b_username
		else:
			# Should not reach here — PvP gated on B login
			session.black_display_name = "對手"
		session.configure_ratings(rating, black_r)
	else:
		session.configure_ratings(rating)
	_update_rating_chip()

func _update_rating_chip() -> void:
	# 2026-11-14: 勝負不再計分；HUD 已無積分晶片，亦不寫入分數文字。
	if _rating_chip == null:
		return
	_rating_chip.visible = false
	_rating_chip.text = ""

func configure_tournament(on: bool) -> void:
	tournament_match = on
	if _tour_hud and not on:
		_tour_hud.visible = false


func set_tournament_hud(text: String) -> void:
	if _tour_hud == null:
		return
	_tour_hud.text = text
	_tour_hud.visible = tournament_match and text != ""
	MangqiUx16Ui.apply_tour_hud_label(_tour_hud)


func human_match_result() -> String:
	if session == null or not session.has_started or not session.is_finished():
		return ""
	if session.human_won():
		return "win"
	if session.human_lost():
		return "loss"
	return "draw"


func _on_end_overlay_closed() -> void:
	if tournament_match:
		tournament_closed.emit()


func _allow_end_rematch() -> bool:
	return not tournament_match


func _on_resign() -> void:
	if not session.has_started or session.is_finished():
		return
	_pause_for_dialog()
	if _resign_confirm:
		_resign_confirm.prompt(MangqiUx16Ui.RESIGN_CONFIRM)


func _on_resign_confirmed() -> void:
	if not session.has_started or session.is_finished():
		return
	session.resign_human()
	_selected = Vector2i(-1, -1)
	_on_game_ended()
	_refresh()

func _on_offer_draw() -> void:
	if not session.can_offer_draw():
		return
	var side := session.side_to_move()
	if session.offer_draw(side):
		_draw_dialog_label.text = "提議求和 — 對方請回應"
		_draw_dialog.visible = true
		_draw_dialog.move_to_front()
		_refresh()

func _on_accept_draw() -> void:
	if session.accept_draw():
		_draw_dialog.visible = false
		_on_game_ended()
		_refresh()

func _on_reject_draw() -> void:
	session.reject_draw()
	_draw_dialog.visible = false
	_clear_status()
	_refresh()

func _on_cell(x: int, y: int) -> void:
	if _ui_paused:
		return
	if not session.has_started or session.is_finished():
		return
	if session.has_pending_draw_offer():
		_clear_status()
		return
	if not session.is_human_to_move():
		_clear_status()
		return
	var board: MangqiBoard = session.rules.board
	var piece: MangqiPiece = board.get_piece(x, y)

	if _selected.x < 0:
		if piece == null:
			return
		if not piece.is_revealed:
			var flip := MangqiMove.new(x, y, x, y, true)
			if session.try_player_move(flip):
				_after_player(Vector2i(x, y), piece.display_name())
			else:
				_clear_status()
			return
		# PvP: either color may move when it's their turn
		if session.mode == MangqiMatchSession.Mode.PVP:
			if not session.colors_assigned():
				return
			if piece.color != session.side_to_move():
				_clear_status()
				return
			_selected = Vector2i(x, y)
			_clear_status()
			_refresh()
			return
		if session.human_color < 0:
			return
		if piece.color == session.human_color:
			_selected = Vector2i(x, y)
			_clear_status()
			_refresh()
		else:
			_clear_status()
		return

	if _selected.x == x and _selected.y == y:
		_selected = Vector2i(-1, -1)
		_clear_status()
		_refresh()
		return

	var move := MangqiMove.new(_selected.x, _selected.y, x, y)
	var target: MangqiPiece = board.get_piece(x, y)
	if target != null:
		move.is_capture = true
	if session.try_player_move(move):
		_selected = Vector2i(-1, -1)
		if move.is_capture:
			_clear_status()
		else:
			_clear_status()
		_after_player()
	else:
		_clear_status()
		_selected = Vector2i(-1, -1)
		_refresh()

func _after_player(flip_cell: Vector2i = Vector2i(-1, -1), flip_name: String = "") -> void:
	_refresh()
	_handle_post_move_ui()
	if session.is_finished():
		_on_game_ended()
		return
	if flip_name != "" and session.colors_assigned() and session.rules.plies_played == 1:
		var luck0 := ""
		if session.flip_was_weighted():
			luck0 = " ·強運"
		_flash_status("翻開：%s！%s。%s" % [flip_name, session.seat_label(), luck0])
	elif flip_name != "":
		var luck := ""
		if session.flip_was_weighted():
			luck = " ·強運"
		_flash_status("翻開：%s！%s" % [flip_name, luck])
	if session.needs_ai_move():
		if not (flip_name != "" and session.rules.plies_played == 1):
			_clear_status()
		_ai_timer.start()

func _handle_post_move_ui() -> void:
	var lines: PackedStringArray = PackedStringArray()
	if session.last_chase_warned and not MangqiChaseDelay.CHASE_WARNINGS_PAUSED:
		lines.append(MangqiChaseDelay.warning_label(session.chase_warning_count()))
	var draw := session.rules.draw_offer
	if draw.non_capture_move_count == draw.NON_CAPTURE_THRESHOLD:
		if draw.should_force_draw():
			lines.append("和局")
		elif draw.condition_met_count == 1:
			lines.append("和局警告（1/3）")
		elif draw.condition_met_count == 2:
			lines.append("和局警告（2/3）")
	if lines.size() > 0:
		var msg := "\n".join(lines)
		_flash_status(msg)
		_flash_warn_banner(msg)
	if draw.should_force_draw() and not session.is_finished():
		session.accept_draw()

func _do_ai_move() -> void:
	if _ui_paused:
		return
	if not session.needs_ai_move():
		_refresh()
		return
	var ok := session.request_ai_move()
	if not ok:
		_clear_status()
	else:
		_clear_status()
		_handle_post_move_ui()
	_refresh()
	if session.is_finished():
		_on_game_ended()

func _on_game_ended() -> void:
	_draw_dialog.visible = false
	_stop_clock()
	_close_options()
	if _result:
		_result.text = session.outcome_text()
	_clear_status()
	_apply_settlement_once()
	_show_end_overlay()

func _apply_settlement_once() -> void:
	# 2026-11-14: 不再 settle／寫回積分；只通知對局已結束。
	if _settlement_applied:
		return
	_settlement_applied = true
	match_settled.emit(null)

func _show_end_overlay() -> void:
	_opaque_end_overlay_if_tournament()
	var sub := ""
	var title := session.outcome_text()
	if session.mode == MangqiMatchSession.Mode.PVP:
		var outcome := session.rules.get_outcome()
		if outcome == MangqiWinCondition.Outcome.DRAW:
			_overlay.show_result(MangqiEndOverlay.Kind.DRAW, title, sub, _allow_end_rematch())
		else:
			_overlay.show_result(MangqiEndOverlay.Kind.PVP_WIN, title, sub, _allow_end_rematch())
	elif session.human_won():
		var win_title := title if title != "" else "你贏了！"
		_overlay.show_result(MangqiEndOverlay.Kind.WIN, win_title, sub, _allow_end_rematch())
	elif session.human_lost():
		var loss_title := title if title != "" else "你輸了！"
		_overlay.show_result(MangqiEndOverlay.Kind.LOSS, loss_title, sub, _allow_end_rematch())
	else:
		_overlay.show_result(MangqiEndOverlay.Kind.DRAW, title, sub, _allow_end_rematch())

func _clear_status() -> void:
	# Jacky 2026-11-14: keep the in-match status line blank. Draw dialogs and
	# end-of-match result overlays are unchanged.
	if _status_flash_tween != null and _status_flash_tween.is_valid():
		_status_flash_tween.kill()
	if _status:
		_status.text = ""
		_status.modulate = Color.WHITE


func _flash_status(_msg: String) -> void:
	_clear_status()

func _flash_warn_banner(text: String) -> void:
	if _warn_bar == null or _warn_label == null:
		return
	_warn_label.text = text
	_warn_bar.visible = true
	if _warn_timer != null:
		_warn_timer.start()

func _hide_warn_banner() -> void:
	if _warn_bar != null:
		_warn_bar.visible = false

func _refresh() -> void:
	_refresh_skill_ui()
	_refresh_seat_chrome()
	_refresh_clock_label()
	if _board and session and session.rules:
		_board.sync_from_board(session.rules.board, _selected, _peek_mark())
	_sync_classic_trays()
	if _draw_btn:
		_draw_btn.disabled = not session.can_offer_draw()
	if session.has_pending_draw_offer():
		_draw_dialog.visible = true
	if not session.has_started:
		_turn.text = "尚未開局"
		return
	if session.is_finished():
		_turn.text = "結束"
		_stop_clock()
		return
	_turn.text = session.turn_who_label()


func _peek_mark() -> Vector2i:
	if session == null or session.rules == null:
		return Vector2i(-1, -1)
	var runtimes: Array = [session.skills, session.skills_b]
	for rt in runtimes:
		if rt == null or not (rt.peeked_cell is Vector2i):
			continue
		var c: Vector2i = rt.peeked_cell
		var piece: MangqiPiece = session.rules.board.get_piece(c.x, c.y)
		if piece == null or not piece.is_on_board or piece.is_revealed or piece.type != MangqiPiece.Type.CHARIOT:
			rt.peeked_cell = null
			continue
		return c
	return Vector2i(-1, -1)

func _refresh_skill_ui() -> void:
	if session == null:
		return
	_apply_skill_button(_skill_btn_left, session.selected_character_id, session.skills, true)
	var has_b: bool = session.mode == MangqiMatchSession.Mode.PVP and session.selected_character_b_id >= 0
	if has_b:
		_apply_skill_button(_skill_btn_right, session.selected_character_b_id, session.skills_b, false)
	elif session.mode == MangqiMatchSession.Mode.PVAI:
		_apply_ai_hidden_skill_button(_skill_btn_right)
	else:
		if _skill_btn_right:
			_skill_btn_right.visible = false

func _apply_skill_button(btn: Button, id: int, runtime, is_left: bool) -> void:
	if btn == null:
		return
	var label: String = MangqiClassicHudChrome.classic_skill_label(id)
	if label == "":
		btn.visible = false
		return
	btn.visible = true
	btn.text = label
	var usable: bool = MangqiClassicHudChrome.skill_is_usable(id)
	var left := 0
	if runtime != null:
		if id == MangqiCornerCast.Id.AJI:
			left = int(runtime.peek_uses_left)
		elif id == MangqiCornerCast.Id.LONGGE:
			left = int(runtime.undo_uses_left)
	var can: bool = usable and left > 0 and session != null and session.has_started and not session.is_finished()
	btn.disabled = not can
	_style_skill_buttons()


func _apply_ai_hidden_skill_button(btn: Button) -> void:
	if btn == null:
		return
	# 單人 AI 技能固定「？？？」（U+FF1F × 3），顯示但不可用，不接角色技能。
	btn.visible = true
	btn.text = MangqiClassicHudChrome.AI_SKILL_HIDDEN_LABEL
	btn.disabled = true
	_style_skill_buttons()


func _on_seat_skill_pressed(is_left: bool) -> void:
	if session == null or session.is_finished():
		return
	if not is_left and session.mode == MangqiMatchSession.Mode.PVAI:
		return
	var id: int = session.selected_character_id if is_left else session.selected_character_b_id
	var rt: MangqiCornerCastRuntime = session.skills if is_left else session.skills_b
	if rt == null or id < 0:
		return
	var result: Dictionary = {}
	if id == MangqiCornerCast.Id.AJI:
		var board = session.rules.board if session.rules else null
		result = rt.try_peek_hidden_chariot(board)
	elif id == MangqiCornerCast.Id.LONGGE:
		result = rt.try_undo_one_ply(session)
	else:
		return
	var msg: String = str(result.get("message", result.get("reason", "")))
	if msg != "":
		_clear_status()
	if bool(result.get("ok", false)) and id == MangqiCornerCast.Id.LONGGE:
		_selected = Vector2i(-1, -1)
		if _ai_timer != null:
			_ai_timer.stop()
	_refresh_skill_ui()
	_refresh()

func _on_skill_pressed() -> void:
	_on_seat_skill_pressed(true)

func _on_undo_pressed() -> void:
	_on_seat_skill_pressed(false)


func _left_color() -> int:
	if session == null:
		return -1
	if session.mode == MangqiMatchSession.Mode.PVAI:
		return session.human_color
	return session.color_for_seat("a")


func _right_color() -> int:
	if session == null:
		return -1
	if session.mode == MangqiMatchSession.Mode.PVAI:
		return session.ai_color
	return session.color_for_seat("b")


func _list_captured_of_color(board: MangqiBoard, color: int) -> Array:
	var out: Array = []
	if board == null or color < 0:
		return out
	var alive := {}
	for t in _RANK_ORDER:
		alive[t] = 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				continue
			if int(p.color) != int(color):
				continue
			alive[p.type] = int(alive[p.type]) + 1
	for t in _RANK_ORDER:
		var cap: int = maxi(0, int(_ROSTER_COUNTS[t]) - int(alive.get(t, 0)))
		for _i in cap:
			out.append({"color": color, "type": t})
	return out


func _sync_classic_trays() -> void:
	if _tray_left == null or _tray_right == null or session == null or session.rules == null:
		return
	var board: MangqiBoard = session.rules.board
	var left_c: int = _left_color()
	var right_c: int = _right_color()
	# Seat-based: left tray = pieces the left player captured = opponent's missing pieces.
	var left_list: Array = []
	var right_list: Array = []
	if session.colors_assigned() and left_c >= 0:
		var opp_left: int = (
			MangqiPiece.ColorSide.BLACK if int(left_c) == int(MangqiPiece.ColorSide.RED) else MangqiPiece.ColorSide.RED
		)
		left_list = _list_captured_of_color(board, opp_left)
	if session.colors_assigned() and right_c >= 0:
		var opp_right: int = (
			MangqiPiece.ColorSide.BLACK if int(right_c) == int(MangqiPiece.ColorSide.RED) else MangqiPiece.ColorSide.RED
		)
		right_list = _list_captured_of_color(board, opp_right)
	_tray_left.set_captured_pieces(left_list)
	_tray_right.set_captured_pieces(right_list)


func _refresh_seat_chrome() -> void:
	if session == null:
		return
	var id_a: int = session.selected_character_id
	if _name_left:
		_name_left.text = MangqiCornerCast.display_name(id_a)
	_apply_avatar(_avatar_left, _avatar_left_frame, id_a, true)

	var id_b: int = session.selected_character_b_id
	if id_b >= 0 and MangqiCornerCast.is_valid_id(id_b):
		if _name_right:
			_name_right.text = MangqiCornerCast.display_name(id_b)
		_apply_avatar(_avatar_right, _avatar_right_frame, id_b, true)
	else:
		if tournament_match and _tournament_opp_at(0) != "":
			var oid := _tournament_opp_at(0)
			if _name_right:
				_name_right.text = MangqiTournamentOpponents.display_name(oid)
			_apply_tournament_avatar(_avatar_right, _avatar_right_frame, oid)
		else:
			var nm := MangqiUx16Ui.COMPUTER_LABEL if session.mode == MangqiMatchSession.Mode.PVAI else "—"
			if _name_right:
				_name_right.text = nm
			if session.mode == MangqiMatchSession.Mode.PVAI:
				_apply_ai_avatar(_avatar_right, _avatar_right_frame)
			else:
				_apply_avatar(_avatar_right, _avatar_right_frame, -1, false)

	var act_left := false
	var act_right := false
	if session.has_started and not session.is_finished():
		if not session.colors_assigned():
			if session.mode == MangqiMatchSession.Mode.PVAI:
				act_left = session.is_human_to_move()
				act_right = not act_left
			else:
				act_left = true
		else:
			var side: int = int(session.side_to_move())
			var lc: int = _left_color()
			if lc >= 0:
				act_left = side == int(lc)
				act_right = not act_left
			else:
				act_left = true
	if _action_left:
		_action_left.visible = act_left
	if _action_right:
		_action_right.visible = act_right
	_style_action_badges()
	call_deferred("_place_action_badges")


func _apply_ai_avatar(bust: TextureRect, frame: Panel) -> void:
	var tex: Texture2D = MangqiClassicHudChrome.load_circular_ai_bust(512)
	var has := tex != null
	if frame:
		var ring := frame.get_node_or_null("ring") as TextureRect
		if has:
			frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
			if ring:
				ring.visible = true
		else:
			frame.add_theme_stylebox_override("panel", MangqiClassicHudChrome.avatar_frame_style(true))
			if ring:
				ring.visible = false
	if bust == null:
		return
	bust.texture = tex
	bust.visible = has


func _apply_avatar(bust: TextureRect, frame: Panel, id: int, has_char: bool) -> void:
	if frame:
		var ring := frame.get_node_or_null("ring") as TextureRect
		if has_char:
			frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
			if ring:
				ring.visible = true
		else:
			frame.add_theme_stylebox_override("panel", MangqiClassicHudChrome.avatar_frame_style(true))
			if ring:
				ring.visible = false
	if bust == null:
		return
	if has_char and MangqiCornerCast.is_valid_id(id):
		bust.texture = MangqiClassicHudChrome.load_circular_bust(id, 512)
		bust.visible = bust.texture != null
	else:
		bust.texture = null
		bust.visible = false


func _start_clock() -> void:
	_clock_start_msec = Time.get_ticks_msec()
	_clock_frozen_sec = 0
	_clock_running = true
	if _clock_timer:
		_clock_timer.start()
	_refresh_clock_label()


func _stop_clock() -> void:
	if _clock_running:
		_clock_frozen_sec = elapsed_seconds()
	_clock_running = false
	if _clock_timer:
		_clock_timer.stop()
	_refresh_clock_label()


func elapsed_seconds() -> int:
	if _clock_running:
		return int((Time.get_ticks_msec() - _clock_start_msec) / 1000.0)
	return _clock_frozen_sec


func _refresh_clock_label() -> void:
	if _clock_label:
		_clock_label.text = MangqiClassicHudChrome.format_clock(elapsed_seconds())


func _resume_clock() -> void:
	var frozen := elapsed_seconds()
	_clock_start_msec = Time.get_ticks_msec() - frozen * 1000
	_clock_frozen_sec = frozen
	_clock_running = true
	if _clock_timer:
		_clock_timer.start()
	_refresh_clock_label()


func _pause_for_dialog() -> void:
	_ui_paused = true
	_clock_paused_by_dialog = _clock_running
	if _clock_running:
		_stop_clock()
	if _ai_timer:
		_ai_timer.stop()


func _on_confirm_cancelled() -> void:
	if session != null and session.has_started and not session.is_finished():
		_ui_paused = false
		if _clock_paused_by_dialog:
			_resume_clock()
		_clock_paused_by_dialog = false
		if session.is_human_to_move() == false:
			if _ai_timer:
				_ai_timer.start()
	else:
		_ui_paused = false
		_clock_paused_by_dialog = false


func _on_return_confirmed() -> void:
	_ui_paused = false
	_clock_paused_by_dialog = false
	request_home.emit()


func _opaque_end_overlay_if_tournament() -> void:
	if not tournament_match or _overlay == null:
		return
	for c in _overlay.get_children():
		if c is ColorRect:
			(c as ColorRect).color = MangqiUx16Ui.opaque_dim_color()
			return


func is_options_open() -> bool:
	return _options_layer != null and _options_layer.visible


func option_item_texts() -> PackedStringArray:
	var out := PackedStringArray()
	if _music_btn:
		out.append(_music_btn.text)
	if _sfx_btn:
		out.append(_sfx_btn.text)
	if _rules_btn:
		out.append(_rules_btn.text)
	if _fullscreen_btn:
		out.append(_fullscreen_btn.text)
	if _return_btn:
		out.append(_return_btn.text)
	return out


func _on_options_pressed() -> void:
	if is_options_open():
		_close_options()
	else:
		_open_options()


func _open_options() -> void:
	_close_rules()
	var prefs: Dictionary = MangqiClassicHudChrome.load_audio_prefs()
	if _music_btn:
		_music_btn.set_pressed_no_signal(bool(prefs["music"]))
	if _sfx_btn:
		_sfx_btn.set_pressed_no_signal(bool(prefs["sfx"]))
	if _fullscreen_btn:
		_fullscreen_btn.set_pressed_no_signal(MangqiClassicHudChrome.is_fullscreen_active())
		MangqiClassicHudChrome.bind_web_fullscreen_sync(_fullscreen_btn)
	_options_layer.visible = true
	_options_layer.move_to_front()
	_place_options_panel()


func _close_options() -> void:
	if _options_layer:
		_options_layer.visible = false


func _place_options_panel() -> void:
	if _options_panel == null or _options_btn == null:
		return
	# Let the panel compute its size first.
	_options_panel.reset_size()
	var min_sz: Vector2 = _options_panel.get_combined_minimum_size()
	if min_sz.x < 160.0:
		min_sz.x = 176.0
	var btn_r: Rect2 = _options_btn.get_global_rect()
	var x: float = btn_r.position.x + btn_r.size.x - min_sz.x
	var y: float = btn_r.position.y + btn_r.size.y + 4.0
	# Prefer staying above the playable grid so the temporary layer does not cover legal cells.
	if _board != null and _board.get_child_count() > 0:
		var board_r: Rect2 = _board.get_global_rect()
		# Ink grid is inset from the art; estimate the top of the playable rows.
		var grid_top: float = board_r.position.y + board_r.size.y * (MangqiBoard2DView.GRID_LINE_TOP / MangqiBoard2DView.BOARD_ART_H)
		if y + min_sz.y > grid_top - 2.0:
			# Slide the menu to the right of the button if there is room, else clamp above the grid.
			var alt_x: float = btn_r.position.x + btn_r.size.x + 6.0
			var alt_y: float = btn_r.position.y
			var vp: Vector2 = get_viewport_rect().size
			if alt_x + min_sz.x <= vp.x - 8.0 and alt_y + min_sz.y <= grid_top - 2.0:
				x = alt_x
				y = alt_y
			else:
				y = maxf(8.0, grid_top - min_sz.y - 4.0)
	x = maxf(8.0, x)
	_options_panel.position = Vector2(x, y)
	_options_panel.size = min_sz


func _on_options_catcher_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if _options_panel != null and _options_panel.get_global_rect().has_point(mb.global_position):
			return
		_close_options()


func _on_music_toggled(pressed: bool) -> void:
	var prefs: Dictionary = MangqiClassicHudChrome.load_audio_prefs()
	MangqiClassicHudChrome.save_and_apply_audio(pressed, bool(prefs["sfx"]))


func _on_sfx_toggled(pressed: bool) -> void:
	var prefs: Dictionary = MangqiClassicHudChrome.load_audio_prefs()
	MangqiClassicHudChrome.save_and_apply_audio(bool(prefs["music"]), pressed)



func _on_fullscreen_toggled(pressed: bool) -> void:
	MangqiClassicHudChrome.set_fullscreen(pressed)


func _on_rules_pressed() -> void:
	_close_options()
	if _rules_layer:
		_rules_layer.visible = true
		_rules_layer.move_to_front()


func _close_rules() -> void:
	if _rules_layer:
		_rules_layer.visible = false


func _on_options_return() -> void:
	_close_options()
	if tournament_match and session != null and session.has_started and not session.is_finished():
		_pause_for_dialog()
		if _return_confirm:
			_return_confirm.prompt(MangqiUx16Ui.RETURN_CONFIRM)
		return
	request_home.emit()
