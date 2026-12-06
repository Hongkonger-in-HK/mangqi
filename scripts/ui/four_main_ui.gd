## Four-player match UI. Classic Gemini4 HUD chrome with two busts per side.
extends Control

signal match_settled(new_rating)
signal request_home
signal tournament_closed

var session: MangqiFourMatchSession
var accounts: MangqiAccountService = null
var player_b_username: String = ""
var seat_usernames: Array = ["", "", "", ""]

var _status: Label
var _turn: Label
## Chosen before the board (four setup). Locked for this visit; 新對局 reuses them.
var _locked_level: MangqiFourMatchSession.AiLevel = MangqiFourMatchSession.AiLevel.HARD
var _locked_mode: MangqiFourMatchSession.Mode = MangqiFourMatchSession.Mode.PVAI
var _ai_timer: Timer
var _board: MangqiBoard2DView
var _captured
var _overlay: MangqiEndOverlay
var _selected: Vector2i = Vector2i(-1, -1)
var _pvp_login_dialog: Control
var _pvp_user: LineEdit
var _pvp_pass: LineEdit
var _pvp_error: Label
var _pending_pvp_level: MangqiFourMatchSession.AiLevel = MangqiFourMatchSession.AiLevel.HARD
var _cast_ids: Array = []
var _color: Label
var _draw_btn: Button
var _skill_btn: Button
var _undo_btn: Button
var _cast_chip: Label
var _bust_left: TextureRect
var _bust_right: TextureRect
var _warn_bar: PanelContainer
var _warn_label: Label
var _warn_timer: Timer
var _draw_dialog: Control
var _draw_dialog_label: Label
var _settlement_applied: bool = false
var empty_seats_are_ai: bool = false
const WARN_SHOW_SECONDS := 5.0

# Classic-style HUD chrome (four seats by half: left PL/OL, right PR/OR).
var _bg: ColorRect
var _bg_art: TextureRect
var _hud_hbox: HBoxContainer
var _side_left: Control
var _side_right: Control
var _top_row: HBoxContainer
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
var _open_line: Label
var _ui_paused: bool = false
var _clock_paused_by_dialog: bool = false
var _clock_start_msec: int = 0
var _clock_frozen_sec: int = 0
var _tray_left
var _tray_right
var _skill_btn_left: Button
var _skill_btn_right: Button
var _skill_row: HBoxContainer
var _skill_bar: PanelContainer
var _skill_seat_left: int = 0
var _skill_seat_right: int = 2
var _options_layer: Control
var _options_catcher: Control
var _options_panel: PanelContainer
var _music_btn: CheckButton
var _sfx_btn: CheckButton
var _fullscreen_btn: CheckButton
var _rules_btn: Button
var _return_btn: Button
var _rules_layer: Control
var _seat_busts: Array = []       # TextureRect [PL, OL, PR, OR]
var _seat_frames: Array = []
var _seat_names: Array = []
var _seat_heads: Array = []
var _action_badges: Array = []    # one per seat
var _action_labels: Array = []

func _ready() -> void:
	MangqiArtTheme.ensure_ui_font()
	session = MangqiFourMatchSession.new()
	_build_ui()
	# Do not auto-start; home configures then calls start_configured_match.

func configure_accounts(svc: MangqiAccountService, pvp_black_user: String = "") -> void:
	accounts = svc
	if pvp_black_user != "":
		player_b_username = pvp_black_user

func configure_empty_seats_are_ai(v: bool) -> void:
	empty_seats_are_ai = v
	if session != null:
		session.empty_seats_are_ai = v


func configure_seats(usernames: Array) -> void:
	seat_usernames = ["", "", "", ""]
	for i in mini(4, usernames.size()):
		seat_usernames[i] = str(usernames[i]).strip_edges()
	if seat_usernames[0] == "" and accounts != null and accounts.is_logged_in():
		seat_usernames[0] = str(accounts.current_player["username"])
	if player_b_username == "":
		for idx in [1, 3]:
			if seat_usernames.size() > idx and str(seat_usernames[idx]).strip_edges() != "":
				player_b_username = str(seat_usernames[idx])
				break
	if session != null:
		session.empty_seats_are_ai = empty_seats_are_ai

func start_configured_match(
	level: MangqiFourMatchSession.AiLevel,
	match_mode: MangqiFourMatchSession.Mode,
	pvp_black_user: String = "",
	cast_ids: Array = []
) -> void:
	if pvp_black_user != "":
		player_b_username = pvp_black_user
		# Do not stuff player B into seat 1 when school-flow pairings already placed them.
		if not empty_seats_are_ai and seat_usernames.size() == 4 and seat_usernames[1] == "":
			var already := false
			for i in 4:
				if str(seat_usernames[i]).strip_edges() == pvp_black_user:
					already = true
			if not already:
				seat_usernames[1] = pvp_black_user
	if cast_ids.size() == 4:
		_cast_ids = cast_ids.duplicate()
	var has_opp := false
	if seat_usernames.size() == 4:
		has_opp = seat_usernames[1] != "" or seat_usernames[3] != ""
	if not has_opp:
		has_opp = player_b_username != ""
	if match_mode == MangqiFourMatchSession.Mode.PVP and not has_opp:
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

	_seat_busts = [null, null, null, null]
	_seat_frames = [null, null, null, null]
	_seat_names = [null, null, null, null]
	_seat_heads = [null, null, null, null]
	_side_left = _make_four_side_column(true)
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
	_status.text = ""
	_status.clip_text = true
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_status.offset_top = 110
	_status.offset_bottom = 140
	_status.z_index = 30
	add_child(_status)
	_open_line = Label.new()
	_open_line.visible = false
	_open_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_open_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_open_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MangqiUx16Ui.apply_tour_hud_label(_open_line)
	# 獨立一行，放在鐘下、大賽小條之後，不再與 _tour_hud 同 y（舊 TOP_WIDE offset_top=140）。
	center.add_child(_open_line)

	_turn = Label.new()
	_turn.visible = false
	center.add_child(_turn)
	_color = Label.new()
	_color.visible = false
	center.add_child(_color)
	_cast_chip = Label.new()
	_cast_chip.visible = false
	center.add_child(_cast_chip)
	_skill_btn = Button.new()
	_skill_btn.visible = false
	_undo_btn = Button.new()
	_undo_btn.visible = false
	# Compact bust aliases kept so older hooks do not crash.
	_bust_left = TextureRect.new()
	_bust_left.visible = false
	_bust_right = TextureRect.new()
	_bust_right.visible = false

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
	warn_style.set_corner_radius_all(4)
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
	_skill_btn_left.pressed.connect(func() -> void: _on_human_skill_pressed(true))
	skill_row.add_child(_skill_btn_left)

	_skill_btn_right = Button.new()
	_skill_btn_right.custom_minimum_size = Vector2(268, 56)
	_skill_btn_right.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skill_btn_right.clip_text = false
	_skill_btn_right.pressed.connect(func() -> void: _on_human_skill_pressed(false))
	skill_row.add_child(_skill_btn_right)
	_skill_btn = _skill_btn_left

	_side_right = _make_four_side_column(false)
	root.add_child(_side_right)

	_ai_timer = Timer.new()
	_ai_timer.one_shot = true
	_ai_timer.wait_time = 0.35
	_ai_timer.timeout.connect(_do_ai_move)
	add_child(_ai_timer)

	_warn_timer = Timer.new()
	_warn_timer.one_shot = true
	_warn_timer.wait_time = WARN_SHOW_SECONDS
	_warn_timer.timeout.connect(func() -> void:
		if _warn_bar != null:
			_warn_bar.visible = false
	)
	add_child(_warn_timer)

	_clock_timer = Timer.new()
	_clock_timer.one_shot = false
	_clock_timer.wait_time = 0.2
	_clock_timer.timeout.connect(_refresh_clock_label)
	add_child(_clock_timer)

	_overlay = MangqiEndOverlay.new()
	_overlay.rematch_requested.connect(_on_new_game)
	# closed is connected below; tournament overrides school return.
	_overlay.closed.connect(_on_end_overlay_closed)
	add_child(_overlay)
	_build_draw_dialog()
	_resign_confirm = MangqiResignConfirmDialog.new()
	_resign_confirm.confirmed.connect(_on_resign_confirmed)
	_resign_confirm.cancelled.connect(_on_confirm_cancelled)
	add_child(_resign_confirm)
	_return_confirm = MangqiResignConfirmDialog.new()
	_return_confirm.confirmed.connect(_on_return_confirmed)
	_return_confirm.cancelled.connect(_on_confirm_cancelled)
	add_child(_return_confirm)
	_build_pvp_login_dialog()
	_build_options_layer()
	_build_rules_layer()
	_style_buttons_under(_pvp_login_dialog)
	_style_buttons_under(_draw_dialog)
	_action_badges.clear()
	_action_labels.clear()
	for i in 4:
		var badge := _make_action_badge()
		_action_badges.append(badge)
		add_child(badge)
	_apply_classic_hud_metrics()
	call_deferred("_place_action_badges")


func _make_four_side_column(is_left: bool) -> Control:
	# Left column = left half (top PL seat 0, bottom OL seat 1).
	# Right column = right half (top PR seat 2, bottom OR seat 3).
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(220, 0)
	col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var seats: Array = [0, 1] if is_left else [2, 3]
	for seat in seats:
		var block := VBoxContainer.new()
		block.add_theme_constant_override("separation", 2)
		block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var head := Control.new()
		head.custom_minimum_size = Vector2(110, 110)
		# Park busts on the outer edge so the board-facing side has room for the
		# 行動鍵; never center them or the badge gets shoved back over the ring.
		head.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if is_left else Control.SIZE_SHRINK_END
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var frame := Panel.new()
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var ring := TextureRect.new()
		ring.name = "ring"
		ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Ring follows team colour (seats 0/2 vs 1/3), not the half column.
		ring.texture = MangqiClassicHudChrome.avatar_ring_texture(int(seat) == 0 or int(seat) == 2, 512)
		frame.add_child(ring)
		var bust := TextureRect.new()
		bust.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bust.offset_left = 8
		bust.offset_top = 8
		bust.offset_right = -8
		bust.offset_bottom = -8
		bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(bust)
		head.add_child(frame)
		block.add_child(head)
		var name_lbl := Label.new()
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.text = "—"
		block.add_child(name_lbl)
		col.add_child(block)
		_seat_heads[seat] = head
		_seat_frames[seat] = frame
		_seat_busts[seat] = bust
		_seat_names[seat] = name_lbl

	var tray = load("res://scripts/ui/classic_captured_tray.gd").new()
	tray.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tray.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(tray)
	if is_left:
		_tray_left = tray
	else:
		_tray_right = tray
	return col


func _make_action_badge() -> Control:
	var wrap := Control.new()
	wrap.visible = false
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.z_index = 25
	wrap.custom_minimum_size = Vector2(80, 80)
	var art := TextureRect.new()
	art.name = "art"
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Programmatic circle (red/black after 分色). Leave the gold PNG on disk unused.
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
		22,
		4
	)
	wrap.add_child(al)
	_action_labels.append(al)
	al.visible = true
	return wrap


func _hud_scale() -> float:
	return MangqiClassicHudChrome.hud_scale(size)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_inside_tree() and _resign_btn != null:
		_apply_classic_hud_metrics()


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
	# Two busts per side: smaller than classic single 221px.
	var av: int = maxi(84, int(round(118.0 * s)))
	var inset: int = maxi(6, int(round(10.0 * s)))
	for frame in _seat_frames:
		if frame == null:
			continue
		var head: Control = frame.get_parent()
		if head:
			head.custom_minimum_size = Vector2(av, av)
		frame.custom_minimum_size = Vector2(av, av)
	for bust in _seat_busts:
		if bust == null:
			continue
		bust.offset_left = inset
		bust.offset_top = inset
		bust.offset_right = -inset
		bust.offset_bottom = -inset
	var name_font: int = maxi(16, int(round(28.0 * s)))
	var name_ol: int = maxi(3, int(round(5.0 * s)))
	for nl in _seat_names:
		if nl:
			C.apply_sticker_label(nl, C.TEXT_FILL_WHITE, C.TEXT_OUTLINE, name_font, name_ol)
	# Reserve a corridor beside each bust for the 行動鍵 (avatar + gap + badge + pad)
	# so placement never has to shove the badge back over the ring to dodge the board.
	var act_reserve: float = maxf(56.0, 80.0 * s)
	var gap_reserve: float = maxf(4.0, 6.0 * s)
	var side_w: float = maxf(float(av) + gap_reserve + act_reserve + 8.0, 200.0 * s)
	if _side_left:
		_side_left.custom_minimum_size = Vector2(side_w, 0)
	if _side_right:
		_side_right.custom_minimum_size = Vector2(side_w, 0)
	for seat in 4:
		if seat >= _seat_heads.size() or _seat_heads[seat] == null:
			continue
		var is_left_head := seat == 0 or seat == 1
		_seat_heads[seat].size_flags_horizontal = (
			Control.SIZE_SHRINK_BEGIN if is_left_head else Control.SIZE_SHRINK_END
		)
	if _skill_bar:
		_skill_bar.add_theme_stylebox_override("panel", C.skill_bar_style(s))
	if _skill_row:
		_skill_row.add_theme_constant_override("separation", maxi(12, int(round(float(C.SZ_SKILL_SEP) * s))))
	_style_skill_buttons()
	if _options_panel:
		for child in _options_panel.find_children("*", "BaseButton", true, false):
			if child is Button:
				(child as Button).add_theme_font_size_override("font_size", maxi(16, int(round(22.0 * s))))
				C.apply_ui_font(child)
	_style_action_badges()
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
		_style_chrome_button(_skill_btn_left, C.SKILL_ART_ORANGE, C.BTN_SKILL_LEFT, r, font, bw, ol, false, s)
		if skill_font != null:
			_skill_btn_left.add_theme_font_override("font", skill_font)
	if _skill_btn_right:
		_skill_btn_right.custom_minimum_size = sz
		_style_chrome_button(_skill_btn_right, C.SKILL_ART_PURPLE, C.BTN_SKILL_RIGHT, r, font, bw, ol, false, s)
		if skill_font != null:
			_skill_btn_right.add_theme_font_override("font", skill_font)


func _seat_piece_color(seat: int) -> int:
	if session == null or session.rules == null or not session.colors_assigned():
		return -1
	# Seats 0/2 are the player team; 1/3 are the opponent team. Coop shares a colour.
	if seat == 0 or seat == 2:
		return int(session.rules.player_color)
	return int(session.rules.opponent_color)


func _style_action_badges() -> void:
	var s: float = _hud_scale()
	var act_font: int = maxi(16, int(round(22.0 * s)))
	var act_ol: int = maxi(3, int(round(4.0 * s)))
	for seat in 4:
		if seat >= _action_badges.size():
			continue
		MangqiClassicHudChrome.apply_action_badge_look(
			_action_badges[seat], _seat_piece_color(seat), act_font, act_ol
		)


func _place_action_badges() -> void:
	var s: float = _hud_scale()
	var act_pref: float = maxf(56.0, 80.0 * s)
	var act_min: float = maxf(48.0, 56.0 * s)
	var gap: float = maxf(4.0, 6.0 * s)
	# Actual columns: left = seats 0,1 (badge to the right of the bust, toward the board);
	# right = seats 2,3 (badge to the left of the bust, toward the board).
	# Never push the badge back over the avatar / selection ring to dodge the board.
	var view := Rect2(global_position, size)
	var board_g := _board.get_global_rect() if _board else Rect2()
	var trays: Array = []
	if _tray_left:
		trays.append(_tray_left.get_global_rect())
	if _tray_right:
		trays.append(_tray_right.get_global_rect())
	for seat in 4:
		if seat >= _action_badges.size() or seat >= _seat_frames.size():
			continue
		var badge: Control = _action_badges[seat]
		var frame: Panel = _seat_frames[seat]
		if badge == null or frame == null or not is_inside_tree():
			continue
		var fr: Rect2 = frame.get_global_rect()
		if fr.size.x < 8.0:
			continue
		var is_left := seat == 0 or seat == 1
		var act: float = act_pref
		var limit_x: float
		if is_left:
			limit_x = board_g.position.x if board_g.size.x > 8.0 else view.end.x
			var avail: float = limit_x - (fr.end.x + gap)
			if avail + 0.5 < act:
				act = clampf(avail, act_min, act_pref)
		else:
			limit_x = board_g.end.x if board_g.size.x > 8.0 else view.position.x
			var avail_r: float = (fr.position.x - gap) - limit_x
			if avail_r + 0.5 < act:
				act = clampf(avail_r, act_min, act_pref)
		var pos: Vector2
		if is_left:
			pos = Vector2(fr.end.x + gap, fr.position.y + (fr.size.y - act) * 0.5)
		else:
			pos = Vector2(fr.position.x - gap - act, fr.position.y + (fr.size.y - act) * 0.5)
		if view.size.x > 8.0:
			# Horizontal clamp must not slide the badge back over the ring.
			if is_left:
				pos.x = clampf(pos.x, fr.end.x + gap, view.end.x - act)
				pos.x = maxf(pos.x, view.position.x)
			else:
				pos.x = clampf(pos.x, view.position.x, fr.position.x - gap - act)
				pos.x = minf(pos.x, view.end.x - act)
			pos.y = clampf(pos.y, view.position.y, view.end.y - act)
		var badge_r := Rect2(pos, Vector2(act, act))
		# If the badge still hits the board, shrink in place beside the ring — do not shove toward the face.
		if board_g.size.x > 8.0 and badge_r.intersects(board_g):
			var room: float = (board_g.position.x - fr.end.x - gap) if is_left else (fr.position.x - gap - board_g.end.x)
			if room >= act_min:
				act = minf(act, room)
				if is_left:
					pos.x = fr.end.x + gap
				else:
					pos.x = fr.position.x - gap - act
				badge_r = Rect2(pos, Vector2(act, act))
		for tr in trays:
			var tray_r: Rect2 = tr
			if tray_r.size.x > 8.0 and badge_r.intersects(tray_r):
				var up_y: float = tray_r.position.y - act - 2.0
				# Keep the badge overlapping the bust's vertical span if possible, never the face horizontally.
				up_y = maxf(up_y, fr.position.y)
				up_y = minf(up_y, fr.end.y - act) if fr.size.y > act else fr.position.y
				if view.size.y > 8.0:
					up_y = clampf(up_y, view.position.y, view.end.y - act)
				pos.y = up_y
				badge_r = Rect2(pos, Vector2(act, act))
		badge.position = pos - global_position
		badge.size = Vector2(act, act)
		badge.custom_minimum_size = Vector2(act, act)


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



func _style_buttons_under(node: Node) -> void:
	if node == null:
		return
	if node is Button:
		var primary: bool = str(node.text) in ["新對局", "確認並開局", "同意"]
		MangqiArtTheme.apply_outline_button(node, primary)
	for c in node.get_children():
		_style_buttons_under(c)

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
	card.add_theme_stylebox_override("panel", MangqiArtTheme.panel_style(true))
	card.custom_minimum_size = Vector2(360, 240)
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
	_pvp_error.add_theme_color_override("font_color", MangqiArtTheme.WARN)
	v.add_child(_pvp_error)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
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
	card.add_theme_stylebox_override("panel", MangqiArtTheme.panel_style(true))
	card.custom_minimum_size = Vector2(320, 160)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	_draw_dialog_label = Label.new()
	_draw_dialog_label.text = "對方提議和棋"
	_draw_dialog_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_draw_dialog_label.add_theme_font_size_override("font_size", 22)
	_draw_dialog_label.add_theme_color_override("font_color", Color(0.45, 0.08, 0.06))
	v.add_child(_draw_dialog_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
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

func _on_new_game() -> void:
	## Reuse the opponent type and difficulty locked when this board was entered. No menus.
	## 新對局 must not rebuild the whole UI (calls _start_new only).
	if tournament_match:
		return
	var level: MangqiFourMatchSession.AiLevel = _locked_level
	var match_mode: MangqiFourMatchSession.Mode = _locked_mode
	if match_mode == MangqiFourMatchSession.Mode.PVP and player_b_username.strip_edges().is_empty():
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
		_pvp_error.text = "請先登入玩家1"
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
	player_b_username = b_user
	_pvp_login_dialog.visible = false
	_start_new(_pending_pvp_level, MangqiFourMatchSession.Mode.PVP)

func _start_new(level: MangqiFourMatchSession.AiLevel, match_mode: MangqiFourMatchSession.Mode) -> void:
	if match_mode == MangqiFourMatchSession.Mode.PVP and player_b_username.strip_edges().is_empty():
		_pending_pvp_level = level
		_show_pvp_login_dialog()
		return
	_selected = Vector2i(-1, -1)
	_settlement_applied = false
	_locked_level = level
	_locked_mode = match_mode
	_ensure_seat0()
	_reroll_ai_cast_corners()
	if _cast_ids.size() == 4:
		session.set_four_cast(_cast_ids)
	_apply_seats_to_session()
	session.start_match(level, match_mode)
	_apply_names()
	_apply_ratings()
	if _draw_dialog:
		_draw_dialog.visible = false
	if _warn_bar:
		_warn_bar.visible = false
	if _overlay:
		_overlay.visible = false
	if _board:
		_board.set_river_divider(true, session.rules.divider_label)
	_start_clock()
	_refresh()
	_refresh_open_line()
	_maybe_schedule_ai()


func _ensure_seat0() -> void:
	if seat_usernames.size() != 4:
		seat_usernames = ["", "", "", ""]
	if seat_usernames[0] == "" and accounts != null and accounts.is_logged_in():
		seat_usernames[0] = str(accounts.current_player["username"])
	if (not empty_seats_are_ai) and seat_usernames[1] == "" and player_b_username != "":
		var already := false
		for i in 4:
			if str(seat_usernames[i]).strip_edges() == player_b_username:
				already = true
		if not already:
			seat_usernames[1] = player_b_username

func _seat_is_ai_for_cast(seat: int) -> bool:
	var u := str(seat_usernames[seat]).strip_edges() if seat < seat_usernames.size() else ""
	if u != "":
		return false
	if empty_seats_are_ai:
		return true
	# Official co-control and school solo: humans own the top seat of both columns (seats 0 and 2)
	# even when all four usernames are empty. Do not treat 0/2 as AI or _reroll
	# will overwrite the player's selected CornerCast.
	return seat == 1 or seat == 3

## Re-pick corners only for AI-controlled seats each match / 新對局.
func _reroll_ai_cast_corners() -> void:
	if _cast_ids.size() != 4:
		return
	var kept: Array = []
	for i in 4:
		if not _seat_is_ai_for_cast(i) and MangqiCornerCast.is_valid_id(int(_cast_ids[i])):
			kept.append(int(_cast_ids[i]))
	var remain: Array = []
	for e in MangqiCornerCast.catalog():
		var cid: int = int(e["id"])
		if cid not in kept:
			remain.append(cid)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(remain.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = remain[i]
		remain[i] = remain[j]
		remain[j] = tmp
	var ri := 0
	for i in 4:
		if _seat_is_ai_for_cast(i):
			if ri >= remain.size():
				break
			_cast_ids[i] = int(remain[ri])
			ri += 1
	print("FOUR_AI_CAST reroll casts=%s seats=%s" % [[
		MangqiCornerCast.display_name(int(_cast_ids[0])),
		MangqiCornerCast.display_name(int(_cast_ids[1])),
		MangqiCornerCast.display_name(int(_cast_ids[2])),
		MangqiCornerCast.display_name(int(_cast_ids[3])),
	], seat_usernames])

func _apply_seats_to_session() -> void:
	_ensure_seat0()
	var ratings: Array = []
	for i in 4:
		var u := str(seat_usernames[i]).strip_edges()
		var r := MangqiEloCalculator.STARTING_RATING
		if u != "" and accounts != null:
			var br = accounts.try_get_rating(u)
			if br != null:
				r = int(br)
		ratings.append(r)
	session.configure_seats(seat_usernames, ratings)

func _apply_names() -> void:
	_ensure_seat0()
	var uname := str(seat_usernames[0]) if seat_usernames[0] != "" else "你"
	session.player_a_username = "" if uname == "你" else uname
	var opp := ""
	if seat_usernames.size() == 4:
		opp = str(seat_usernames[1]) if seat_usernames[1] != "" else str(seat_usernames[3])
	if opp == "" and player_b_username != "":
		opp = player_b_username
	if session.mode == MangqiFourMatchSession.Mode.PVP:
		session.human_display_name = uname
		session.opponent_display_name = opp if opp != "" else "對手"
		session.player_b_username = opp
		if opp != "":
			player_b_username = opp
	else:
		session.human_display_name = "你"
		session.opponent_display_name = MangqiUx16Ui.COMPUTER_LABEL if opp == "" else opp
		session.player_b_username = opp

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
	else:
		request_home.emit()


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
	session.resign_current()
	_selected = Vector2i(-1, -1)
	_on_game_ended()
	_refresh()

func _on_cell(x: int, y: int) -> void:
	if _ui_paused:
		return
	if not session.has_started or session.is_finished():
		return
	if session.has_pending_draw_offer():
		_status.text = "請先回應和棋提議。"
		return
	if not session.is_human_to_move():
		_status.text = "請等對手／電腦走完。"
		return
	var board: MangqiBoard = session.rules.board
	var piece: MangqiPiece = board.get_piece(x, y)
	var acting: int = session.rules.acting_color()

	if _selected.x < 0:
		if piece == null:
			return
		if not piece.is_revealed:
			var flip := MangqiMove.new(x, y, x, y, true)
			if session.try_player_move(flip):
				_after_player(piece.display_name())
			else:
				_status.text = "此步不合法（須在本半翻棋；首步須左半翻）。"
			return
		if not session.colors_assigned():
			return
		if acting < 0 or piece.color != acting:
			_status.text = "不能移動此棋（非本回合方或非本半）。"
			return
		if not session.rules.is_on_half(x, session.rules.current_half()):
			_status.text = "現在只能操作%s。" % session.rules.half_label()
			return
		_selected = Vector2i(x, y)
		_status.text = "已選 %s — 點鄰格走／吃。" % piece.display_name()
		_refresh()
		return

	if _selected.x == x and _selected.y == y:
		_selected = Vector2i(-1, -1)
		_status.text = "已取消選擇。"
		_refresh()
		return

	var move := MangqiMove.new(_selected.x, _selected.y, x, y)
	var target: MangqiPiece = board.get_piece(x, y)
	if target != null:
		move.is_capture = true
	if session.try_player_move(move):
		_selected = Vector2i(-1, -1)
		_status.text = "吃子成功。" if move.is_capture else "移動完成。"
		_after_player()
	else:
		_status.text = "非法走法（須本半鄰格；河界未清不可越）。"
		_selected = Vector2i(-1, -1)
		_refresh()

func _after_player(flip_name: String = "") -> void:
	_refresh()
	if flip_name != "" and session.colors_assigned() and session.rules.plies_played == 1:
		_status.text = "翻開：%s！%s" % [flip_name, session.color_status_text()]
	elif flip_name != "":
		_status.text = "翻開：%s" % flip_name
	_handle_post_move_ui()
	if session.is_finished():
		_on_game_ended()
		return
	_maybe_schedule_ai()

func _maybe_schedule_ai() -> void:
	if _ui_paused:
		return
	if session.needs_ai_move():
		_status.text = "電腦思考中…"
		_ai_timer.start()

func _do_ai_move() -> void:
	if _ui_paused:
		return
	if not session.needs_ai_move():
		_refresh()
		return
	var ok := session.request_ai_move()
	if not ok:
		_status.text = "電腦無法走步。"
	else:
		_status.text = "電腦已走。"
	_refresh()
	_handle_post_move_ui()
	if session.is_finished():
		_on_game_ended()
		return
	# AI may pass into another AI phase (rare); keep draining.
	if session.needs_ai_move():
		_ai_timer.start()

func _on_game_ended() -> void:
	if _draw_dialog:
		_draw_dialog.visible = false
	_stop_clock()
	_status.text = "對局結束。"
	_apply_settlement_once()
	_opaque_end_overlay_if_tournament()
	var title := session.outcome_text()
	var sub := _elo_subtext()
	var outcome := session.rules.get_outcome()
	if outcome == MangqiWinCondition.Outcome.DRAW:
		_overlay.show_result(MangqiEndOverlay.Kind.DRAW, title, sub, _allow_end_rematch())
	elif session.mode == MangqiFourMatchSession.Mode.PVAI:
		if session.human_won():
			_overlay.show_result(MangqiEndOverlay.Kind.WIN, title if title != "" else "你贏了！", sub, _allow_end_rematch())
		elif session.human_lost():
			_overlay.show_result(MangqiEndOverlay.Kind.LOSS, title if title != "" else "你輸了！", sub, _allow_end_rematch())
		else:
			_overlay.show_result(MangqiEndOverlay.Kind.DRAW, title, sub, _allow_end_rematch())
	else:
		_overlay.show_result(MangqiEndOverlay.Kind.PVP_WIN, title, sub, _allow_end_rematch())

## Status line from current-half legal actions (flip / move / capture). Shared with headless check.
static func action_status_text(rules: MangqiFourMatchRules) -> String:
	if rules == null:
		return ""
	var half_txt: String = rules.half_label()
	var has_flip: bool = false
	var has_pure_move: bool = false
	var has_capture: bool = false
	for m in rules.get_legal_moves():
		var mv: MangqiMove = m
		if mv == null:
			continue
		if mv.is_flip:
			has_flip = true
		elif mv.is_capture:
			has_capture = true
		else:
			has_pure_move = true
	var has_walk: bool = has_pure_move or has_capture
	if has_flip and has_walk:
		return "可翻、可走（%s）" % half_txt
	# Flip-only / move-only / capture-only used to be teaching「請…」lines; leave empty
	# so _refresh keeps a result / thinking / error status already on the label.
	if has_flip or has_capture or has_pure_move:
		return ""
	# Zero legal → PASS should have advanced; keep half label correct if still here.
	return "（%s）" % half_txt

func _refresh() -> void:
	if _board and session and session.rules:
		# Shade flips with the phase in this same call, not on a later sync.
		if session.has_started:
			_board.set_four_blind_shade(session.rules.current_half() == MangqiFourMatchRules.Half.LEFT)
		else:
			_board.clear_four_blind_shade()
		_board.sync_from_board(session.rules.board, _selected, _peek_mark())
		_sync_four_trays()
	_refresh_skill_ui()
	if _draw_btn:
		_draw_btn.disabled = not session.can_offer_draw()
	if _color:
		_color.text = session.color_status_text() if session.has_started else "色未定"
	_refresh_busts()
	if not session.has_started:
		_turn.text = "尚未開局"
		return
	if session.is_finished():
		_turn.text = "結束"
		return
	_turn.text = session.turn_who_label()
	_turn.add_theme_color_override("font_color", MangqiArtTheme.TEXT_PRIMARY)
	# Update status prompt when it is a human seat to move; keep AI/end result lines otherwise.
	# Keep selection hint while a piece is selected.
	if session.is_human_to_move() and _selected.x < 0 and not session.has_pending_draw_offer():
		var action_txt: String = action_status_text(session.rules)
		if action_txt != "":
			_status.text = action_txt
	_refresh_busts()

func _refresh_busts() -> void:
	if _seat_busts.size() < 4:
		return
	for seat in 4:
		_apply_seat_chrome(seat)
	_refresh_action_badges()


func _apply_ratings() -> void:
	if session.seat_usernames.size() == 4 and session.human_seat_count() > 0:
		session.player_rating = session._team_avg_rating(true)
		session.opponent_rating = session._team_avg_rating(false)
		return
	var rating := MangqiEloCalculator.STARTING_RATING
	if accounts != null and accounts.is_logged_in():
		rating = int(accounts.current_player["rating"])
	if session.mode == MangqiFourMatchSession.Mode.PVP and player_b_username != "" and accounts != null:
		var br = accounts.try_get_rating(player_b_username)
		var opp := MangqiEloCalculator.STARTING_RATING if br == null else int(br)
		session.configure_ratings(rating, opp)
	else:
		session.configure_ratings(rating)

func _handle_post_move_ui() -> void:
	var banner := MangqiFourMatchSession.warning_banner_text(session.last_chase_warned, session.rules.draw_offer, session.rules.chase_delay.warning_count if session.rules.chase_delay else 0)
	if banner != "":
		_status.text = banner
		if _warn_label != null and _warn_bar != null:
			_warn_label.text = banner
			_warn_bar.visible = true
			if _warn_timer != null:
				_warn_timer.start()
	if session.rules.draw_offer != null and session.rules.draw_offer.should_force_draw() and not session.is_finished():
		session.accept_draw()

func _on_offer_draw() -> void:
	if not session.can_offer_draw():
		return
	if session.offer_draw():
		_draw_dialog_label.text = "提議和棋 — 對方請回應"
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
	_status.text = "已拒絕和棋；無吃子連計已重置。"
	_refresh()

func _apply_settlement_once() -> void:
	# 2026-11-14: 不再 settle／寫回積分。
	if _settlement_applied:
		return
	_settlement_applied = true
	match_settled.emit(null)

func _elo_subtext() -> String:
	# 2026-11-14: 結束畫面不再顯示積分／Elo 增減。
	return ""

func _peek_mark() -> Vector2i:
	if session == null:
		return Vector2i(-1, -1)
	# Prefer current-phase peek; else any player-half AJI mark (PvAI 窺車標記勿因換半消失)。
	var cands: Array = [session.runtime_for_current_phase()]
	if session.mode == MangqiFourMatchSession.Mode.PVAI:
		cands.append(session.runtime_player_left())
		cands.append(session.runtime_player_right())
	for rt0 in cands:
		var rt: MangqiCornerCastRuntime = rt0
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
	# Only human seats get skill buttons. Never show 「？？？」 for AI.
	var humans: Array = _human_skill_seats()
	_skill_seat_left = int(humans[0]) if humans.size() >= 1 else -1
	_skill_seat_right = int(humans[1]) if humans.size() >= 2 else -1
	_apply_human_skill_button(_skill_btn_left, _skill_seat_left)
	_apply_human_skill_button(_skill_btn_right, _skill_seat_right)
	if _undo_btn:
		_undo_btn.visible = false

func _on_skill_pressed() -> void:
	if session == null or session.is_finished():
		return
	var rt: MangqiCornerCastRuntime = session.runtime_for_current_phase()
	if rt == null or rt.character_id != MangqiCornerCast.Id.AJI:
		return
	var result: Dictionary = session.try_active_peek()
	var msg := str(result.get("message", result.get("reason", "")))
	if msg != "":
		_status.text = msg
	_refresh()

func _on_undo_pressed() -> void:
	if session == null or session.is_finished():
		return
	var result: Dictionary = session.try_active_undo()
	var msg := str(result.get("message", result.get("reason", "")))
	if msg != "":
		_status.text = msg
	if bool(result.get("ok", false)):
		_selected = Vector2i(-1, -1)
		if _ai_timer != null:
			_ai_timer.stop()
	_refresh()


func _human_skill_seats() -> Array:
	var named: Array = []
	for i in 4:
		var u := str(seat_usernames[i]).strip_edges() if i < seat_usernames.size() else ""
		if u != "":
			named.append(i)
	if not named.is_empty():
		return named
	# Unconfigured / solo school: the human plays seats 0 and 2.
	return [0, 2]


func _seat_is_human(seat: int) -> bool:
	if session != null and session.has_method("_seat_has_human_controller"):
		return bool(session._seat_has_human_controller(seat))
	return seat in _human_skill_seats()


func _cast_id_for_seat(seat: int) -> int:
	if _cast_ids.size() > seat:
		return int(_cast_ids[seat])
	if session != null and session.cast_ids.size() > seat:
		return int(session.cast_ids[seat])
	return -1


func _apply_seat_chrome(seat: int) -> void:
	if seat < 0 or seat >= _seat_busts.size():
		return
	var bust: TextureRect = _seat_busts[seat]
	var frame: Panel = _seat_frames[seat]
	var name_lbl: Label = _seat_names[seat]
	var human := _seat_is_human(seat)
	var cid := _cast_id_for_seat(seat)
	if human:
		if name_lbl:
			var nm := MangqiCornerCast.display_name(cid) if MangqiCornerCast.is_valid_id(cid) else "—"
			if _seat_shows_you(seat):
				name_lbl.text = MangqiUx16Ui.you_label(nm)
			else:
				name_lbl.text = nm
		_apply_avatar(bust, frame, cid, MangqiCornerCast.is_valid_id(cid))
	else:
		var seat_opp := 0 if seat == 1 else (1 if seat == 3 else -1)
		var oid := _tournament_opp_at(seat_opp) if tournament_match else ""
		if oid != "":
			if name_lbl:
				name_lbl.text = MangqiTournamentOpponents.display_name(oid)
			_apply_tournament_avatar(bust, frame, oid)
		else:
			if name_lbl:
				name_lbl.text = MangqiUx16Ui.COMPUTER_LABEL
			_apply_ai_avatar(bust, frame)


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


func _refresh_action_badges() -> void:
	var phase := -1
	if session != null and session.has_started and not session.is_finished() and session.rules != null:
		phase = int(session.rules.phase) % 4
	for seat in 4:
		if seat >= _action_badges.size():
			continue
		var badge: Control = _action_badges[seat]
		if badge:
			badge.visible = seat == phase
	_style_action_badges()
	_place_action_badges()


func _apply_human_skill_button(btn: Button, seat: int) -> void:
	if btn == null:
		return
	if seat < 0 or session == null or not session.has_started:
		btn.visible = false
		return
	var rt: MangqiCornerCastRuntime = session.runtime_for_seat(seat)
	var cid := _cast_id_for_seat(seat)
	if not MangqiCornerCast.is_valid_id(cid):
		btn.visible = false
		return
	# Match classic HUD labels only: 棋力／窺車／強運／回棋（每局 1）. Never skill_button_label().
	var label: String = MangqiClassicHudChrome.classic_skill_label(cid)
	if label == "":
		btn.visible = false
		return
	btn.visible = true
	btn.text = label
	var can := false
	if rt != null and not session.is_finished():
		var gate := session.skill_gate(rt)
		if rt.character_id == MangqiCornerCast.Id.AJI:
			can = gate == "" and rt.peek_uses_left > 0
		elif rt.character_id == MangqiCornerCast.Id.LONGGE:
			can = session.undo_runtime_available() == rt
		else:
			can = false
	btn.disabled = not can
	_style_skill_buttons()


func _on_human_skill_pressed(is_left: bool) -> void:
	if session == null or session.is_finished():
		return
	var seat: int = _skill_seat_left if is_left else _skill_seat_right
	var rt: MangqiCornerCastRuntime = session.runtime_for_seat(seat) if seat >= 0 else null
	if rt == null:
		return
	var result: Dictionary = {}
	if rt.character_id == MangqiCornerCast.Id.AJI:
		result = session.try_active_peek()
	elif rt.character_id == MangqiCornerCast.Id.LONGGE:
		result = session.try_active_undo()
	else:
		return
	var msg := str(result.get("message", result.get("reason", "")))
	if msg != "":
		_status.text = msg
	if bool(result.get("ok", false)) and rt.character_id == MangqiCornerCast.Id.LONGGE:
		_selected = Vector2i(-1, -1)
		if _ai_timer != null:
			_ai_timer.stop()
	_refresh()


func _sync_four_trays() -> void:
	if _tray_left == null or _tray_right == null or session == null or session.rules == null:
		return
	var board: MangqiBoard = session.rules.board
	var left_list: Array = []
	var right_list: Array = []
	if session.colors_assigned():
		var player_c: int = session.rules.player_color
		var opp_c: int = session.rules.opponent_color
		# Left tray = player team captures = opponent colour missing from the board.
		if opp_c >= 0:
			left_list = _list_captured_of_color(board, opp_c)
		if player_c >= 0:
			right_list = _list_captured_of_color(board, player_c)
	_tray_left.set_captured_pieces(left_list)
	_tray_right.set_captured_pieces(right_list)


func _list_captured_of_color(board: MangqiBoard, color: int) -> Array:
	const RANK_ORDER: Array = [
		MangqiPiece.Type.GENERAL,
		MangqiPiece.Type.CHARIOT,
		MangqiPiece.Type.HORSE,
		MangqiPiece.Type.CANNON,
		MangqiPiece.Type.ELEPHANT,
		MangqiPiece.Type.ADVISOR,
		MangqiPiece.Type.SOLDIER,
	]
	const ROSTER: Dictionary = {
		MangqiPiece.Type.GENERAL: 1,
		MangqiPiece.Type.CHARIOT: 2,
		MangqiPiece.Type.HORSE: 2,
		MangqiPiece.Type.CANNON: 2,
		MangqiPiece.Type.ELEPHANT: 2,
		MangqiPiece.Type.ADVISOR: 2,
		MangqiPiece.Type.SOLDIER: 5,
	}
	var out: Array = []
	if board == null or color < 0:
		return out
	var alive := {}
	for t in RANK_ORDER:
		alive[t] = 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				continue
			if int(p.color) != int(color):
				continue
			alive[p.type] = int(alive[p.type]) + 1
	for t in RANK_ORDER:
		var cap: int = maxi(0, int(ROSTER[t]) - int(alive.get(t, 0)))
		for _i in cap:
			out.append({"color": color, "type": t})
	return out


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
		_maybe_schedule_ai()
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


func _seat_shows_you(seat: int) -> bool:
	# Local player seats are 0 and 2 (top of both columns). A distinct other
	# human on seats 1/3 is not labelled 你.
	if not _seat_is_human(seat):
		return false
	var u0 := str(seat_usernames[0]).strip_edges() if seat_usernames.size() > 0 else ""
	var u := str(seat_usernames[seat]).strip_edges() if seat < seat_usernames.size() else ""
	if u != "" and u0 != "" and u != u0 and (seat == 1 or seat == 3):
		return false
	return seat == 0 or seat == 2 or (u != "" and u == u0)


func _refresh_open_line() -> void:
	if _open_line == null:
		return
	var you0 := _seat_shows_you(0)
	var you2 := _seat_shows_you(2)
	var cpu1 := not _seat_is_human(1)
	var cpu3 := not _seat_is_human(3)
	if you0 and you2 and cpu1 and cpu3:
		var a := MangqiCornerCast.display_name(_cast_id_for_seat(0))
		var b := MangqiCornerCast.display_name(_cast_id_for_seat(2))
		var c := MangqiTournamentOpponents.display_name(_tournament_opp_at(0)) if tournament_match else ""
		var d := MangqiTournamentOpponents.display_name(_tournament_opp_at(1)) if tournament_match else ""
		_open_line.text = MangqiUx16Ui.four_open_sentence(a, b, c, d)
		_open_line.visible = true
	else:
		_open_line.visible = false


func _refresh_clock_label() -> void:
	if _clock_label:
		_clock_label.text = MangqiClassicHudChrome.format_clock(elapsed_seconds())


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
	if _options_layer == null or _options_btn == null:
		return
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
	var btn_r: Rect2 = _options_btn.get_global_rect()
	var sz := Vector2(200, 180)
	if _options_panel:
		_options_panel.reset_size()
		sz = _options_panel.get_combined_minimum_size()
		var local: Vector2 = Vector2(btn_r.position.x, btn_r.position.y + btn_r.size.y + 6) - global_position
		if local.x + sz.x > size.x - 8:
			local.x = size.x - sz.x - 8
		if local.y + sz.y > size.y - 8:
			local.y = btn_r.position.y - global_position.y - sz.y - 6
		_options_panel.position = local
		_options_panel.size = sz


func _close_options() -> void:
	if _options_layer:
		_options_layer.visible = false


func _on_options_catcher_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if _options_panel and _options_panel.get_global_rect().has_point(mb.global_position):
			return
		_close_options()


func _on_options_return() -> void:
	_close_options()
	if tournament_match and session != null and session.has_started and not session.is_finished():
		_pause_for_dialog()
		if _return_confirm:
			_return_confirm.prompt(MangqiUx16Ui.RETURN_CONFIRM)
		return
	request_home.emit()


func _on_music_toggled(on: bool) -> void:
	var prefs: Dictionary = MangqiClassicHudChrome.load_audio_prefs()
	MangqiClassicHudChrome.apply_audio_prefs(on, bool(prefs["sfx"]))
	MangqiClassicHudChrome.save_audio_prefs(on, bool(prefs["sfx"]))


func _on_sfx_toggled(on: bool) -> void:
	var prefs: Dictionary = MangqiClassicHudChrome.load_audio_prefs()
	MangqiClassicHudChrome.apply_audio_prefs(bool(prefs["music"]), on)
	MangqiClassicHudChrome.save_audio_prefs(bool(prefs["music"]), on)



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
