## 疊棋（立體暗棋）主介面：經典雙欄 HUD + Jacky 4×4 頂視盤 + 隸書棋。
## 技能可用性仍以立體現有規則為準（樂天、回棋本輪維持暫不可用，不新開投能）。
extends Control

signal match_settled(new_rating)
signal request_home
signal tournament_closed

var session: MangqiStackSession
var accounts: MangqiAccountService = null

var _status: Label
var _turn: Label
var _hint: Label
var _board: MangqiStackBoardView
var _overlay: MangqiEndOverlay
var _selected: Vector2i = Vector2i(-1, -1)
var _ai_timer: Timer
var _locked_mode: MangqiStackSession.Mode = MangqiStackSession.Mode.PVAI
var _pending_stack_diff: int = -1
var _action_row: HBoxContainer
var _flip_btn: Button
var _choice_panel: PanelContainer
var _choice_flip_btn: Button
var _choice_move_btn: Button
var _choice_eat_btn: Button
var _choice_cancel_btn: Button
var _pending_choice_to: Vector2i = Vector2i(-1, -1)
var _pending_flip: MangqiStackMove = null
var _pending_move: MangqiStackMove = null
var _pending_eat: MangqiStackMove = null
var _capture_choice_btn: Button  # compat alias → eat
var _step_choice_btn: Button  # compat alias → move
var _vcapture_btn: Button  # compat alias → eat
var _cast_chip: Label
var _skill_btn: Button
var _skill_disabled_label: Label
var _pending_character_id: int = MangqiCornerCast.DEFAULT_ID
var _pending_character_b_id: int = -1
var _bust_left: TextureRect
var _bust_right: TextureRect
var _board_error_layer: Control = null
var _board_error_label: Label = null
var _board_load_failed: bool = false

# Classic two-column HUD (Jacky 2026-11-21). Hidden compat nodes stay for smoke.
var _bg: ColorRect
var _bg_art: TextureRect
var _plate_left: Panel
var _plate_right: Panel
var _hud_hbox: HBoxContainer
var _side_left: Control
var _side_right: Control
var _avatar_left: TextureRect
var _avatar_right: TextureRect
var _avatar_left_frame: Panel
var _avatar_right_frame: Panel
var _name_left: Label
var _name_right: Label
var _resign_btn: Button
var _draw_btn: Button
var _options_btn: Button
var _clock_label: Label
var _skill_bar: PanelContainer
var _skill_row: HBoxContainer
var _skill_btn_left: Button
var _skill_btn_right: Button
var _action_left: Control
var _action_right: Control
var _options_layer: Control
var _options_catcher: ColorRect
var _options_panel: PanelContainer
var _music_btn: CheckButton
var _sfx_btn: CheckButton
var _fullscreen_btn: CheckButton
var _rules_btn: Button
var _return_btn: Button
var _rules_layer: Control
var _clock_timer: Timer
var _clock_start_msec: int = 0
var _clock_running: bool = false
var _clock_frozen_sec: int = 0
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
var _left_color_cached: int = -1
var _compat_box: Control


const LABEL_LETIAN_DISABLED := "樂天（立體暫不可用）"
const LABEL_LONGGE_DISABLED := "回棋（立體暫不可用）"

const UI_DIR := "res://assets/stack/ui/"
const UI_PLATE := "res://assets/stack/ui/btn_action_plate.png"
const UI_FLIP := "res://assets/stack/ui/btn_action_flip.png"
const UI_MOVE := "res://assets/stack/ui/btn_action_move.png"
const UI_CANCEL := "res://assets/stack/ui/btn_action_cancel.png"
const UI_EAT := "res://assets/stack/ui/btn_action_eat.png"
const UI_TEXT := Color("#634033")
const UI_BTN_SIZE := Vector2(300, 68)
const UI_BTN_GAP := 12
# display_name → prebaked labeled eat PNG (full smooth outline, no NinePatch)
const UI_EAT_BY_NAME := {
	"車": "res://assets/stack/ui/btn_action_eat_ju.png",
	"馬": "res://assets/stack/ui/btn_action_eat_ma.png",
	"炮": "res://assets/stack/ui/btn_action_eat_pao.png",
	"士": "res://assets/stack/ui/btn_action_eat_shi.png",
	"仕": "res://assets/stack/ui/btn_action_eat_shi_advisor_red.png",
	"象": "res://assets/stack/ui/btn_action_eat_xiang.png",
	"相": "res://assets/stack/ui/btn_action_eat_xiang_red.png",
	"卒": "res://assets/stack/ui/btn_action_eat_zu.png",
	"兵": "res://assets/stack/ui/btn_action_eat_bing.png",
	"將": "res://assets/stack/ui/btn_action_eat_jiang.png",
	"帥": "res://assets/stack/ui/btn_action_eat_shi_general.png",
}

func _ready() -> void:
	MangqiArtTheme.ensure_ui_font()
	session = MangqiStackSession.new()
	_build_ui()

var player_b_username: String = ""
var _settlement_applied: bool = false

func configure_accounts(svc: MangqiAccountService, pvp_black_user: String = "") -> void:
	accounts = svc
	if pvp_black_user != "":
		player_b_username = pvp_black_user

func configure_character(id: int, id_b: int = -1) -> void:
	_pending_character_id = id if MangqiCornerCast.is_valid_id(id) else MangqiCornerCast.DEFAULT_ID
	# id_b is display-only (duo opponent bust). Skills still use the single session character.
	if MangqiCornerCast.is_valid_id(id_b) and id_b != _pending_character_id:
		_pending_character_b_id = id_b
	else:
		_pending_character_b_id = -1
	if session != null:
		session.set_character(_pending_character_id)
	_refresh_skill_ui()
	_refresh_busts()

func start_configured_match(match_mode: MangqiStackSession.Mode, pvp_black_user: String = "", ai_diff: int = -1) -> void:
	if pvp_black_user != "":
		player_b_username = pvp_black_user
	_locked_mode = match_mode
	_pending_stack_diff = ai_diff
	_start_new()

func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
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
	_draw_btn.disabled = true
	_draw_btn.tooltip_text = "立體暫不支援求和"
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

	# Hidden compat labels (older smoke / shot scripts).
	_turn = Label.new()
	_turn.visible = false
	center.add_child(_turn)
	_status = Label.new()
	_status.visible = false
	_status.clip_text = true
	add_child(_status)
	_hint = Label.new()
	_hint.text = ""
	_hint.visible = false
	add_child(_hint)

	# Hidden camera / flip row — no longer the main chrome.
	_action_row = HBoxContainer.new()
	_action_row.visible = false
	_action_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_action_row)
	_flip_btn = Button.new()
	_flip_btn.text = "翻開頂層"
	_flip_btn.visible = false
	_flip_btn.pressed.connect(_on_flip_selected)
	_action_row.add_child(_flip_btn)

	_board = MangqiStackBoardView.new()
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.custom_minimum_size = Vector2(480, 480)
	_board.cell_clicked.connect(_on_cell)
	_board.board_init_failed.connect(_on_board_init_failed)
	center.add_child(_board)

	_skill_bar = PanelContainer.new()
	_skill_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_skill_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_skill_bar)
	_skill_row = HBoxContainer.new()
	_skill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_skill_row.add_theme_constant_override("separation", 20)
	_skill_bar.add_child(_skill_row)
	_skill_btn_left = Button.new()
	_skill_btn_left.custom_minimum_size = Vector2(268, 56)
	_skill_btn_left.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skill_btn_left.clip_text = false
	_skill_btn_left.pressed.connect(_on_visible_skill_pressed.bind(true))
	_skill_row.add_child(_skill_btn_left)
	_skill_btn_right = Button.new()
	_skill_btn_right.custom_minimum_size = Vector2(268, 56)
	_skill_btn_right.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skill_btn_right.clip_text = false
	_skill_btn_right.pressed.connect(_on_visible_skill_pressed.bind(false))
	_skill_row.add_child(_skill_btn_right)

	_side_right = _make_side_column(false)
	root.add_child(_side_right)

	# Compat skill / cast nodes live in a hidden parent so smoke can still read .visible.
	_compat_box = Control.new()
	_compat_box.visible = false
	_compat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_compat_box)
	_cast_chip = Label.new()
	_cast_chip.text = "投能：金金"
	_compat_box.add_child(_cast_chip)
	_skill_btn = Button.new()
	_skill_btn.text = "無技能"
	_skill_btn.visible = false
	_skill_btn.pressed.connect(_on_skill_pressed)
	_compat_box.add_child(_skill_btn)
	_skill_disabled_label = Label.new()
	_skill_disabled_label.visible = false
	_compat_box.add_child(_skill_disabled_label)

	_build_board_error_layer(self)
	call_deferred("_check_board_init_after_ready")

	_ai_timer = Timer.new()
	_ai_timer.one_shot = true
	_ai_timer.wait_time = 0.4
	_ai_timer.timeout.connect(_do_ai_move)
	add_child(_ai_timer)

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
	_build_choice_popup()
	_build_options_layer()
	_build_rules_layer()

	_action_left = _make_action_badge(true)
	_action_right = _make_action_badge(false)
	add_child(_action_left)
	add_child(_action_right)
	_apply_classic_hud_metrics()
	call_deferred("_place_action_badges")


func _start_new() -> void:
	_selected = Vector2i(-1, -1)
	_left_color_cached = -1
	session.set_character(_pending_character_id)
	if _locked_mode == MangqiStackSession.Mode.PVAI and _pending_stack_diff >= 0:
		session.start(_locked_mode, _pending_stack_diff)
	else:
		session.start(_locked_mode)
	if _board_load_failed or (_board != null and not _board.board_init_ok):
		_show_board_load_error(_board.board_init_error_zh if _board else "")
		_lock_match_controls(true)
		if _clock_running:
			_stop_clock()
		return
	_board.set_board(session.rules.board)
	_board.set_selected(_selected)
	_board.set_highlights([])
	_board.set_peek_mark(Vector2i(-1, -1))
	_flip_btn.visible = false
	_hide_choice_popup()
	_refresh_hud()
	if _board_is_playable():
		_lock_match_controls(false)
		_start_clock()
		_schedule_ai_if_needed()
	else:
		# 預載已完、立體棋盤仍在 deferred 時：鐘不走、認輸／求和／選項不可按，等 notify_board_playable。
		_waiting_board_playable = true
		_lock_match_controls(true)


var _waiting_board_playable: bool = false


func _board_is_playable() -> bool:
	return (
		_board != null
		and not _board_load_failed
		and bool(_board.get("board_init_ok"))
		and bool(_board.get("heavy_init_done"))
	)


func _lock_match_controls(locked: bool) -> void:
	if _resign_btn:
		_resign_btn.disabled = locked
	if _options_btn:
		_options_btn.disabled = locked
	if _draw_btn:
		# 解鎖時不強開求和；開始時本就 disabled，由對局邏輯再開。
		if locked:
			_draw_btn.disabled = true


func notify_board_playable() -> void:
	if _board_load_failed or (_board != null and not _board.board_init_ok):
		_waiting_board_playable = false
		_lock_match_controls(true)
		if _clock_running:
			_stop_clock()
		_show_board_load_error(_board.board_init_error_zh if _board else "")
		return
	if not _board_is_playable():
		return
	_waiting_board_playable = false
	_lock_match_controls(false)
	if not _clock_running:
		_start_clock()
	_refresh_hud()
	_schedule_ai_if_needed()

func _build_board_error_layer(parent: Control) -> void:
	## 3D／紋理失敗時顯示繁中錯誤＋回主畫面（不可白屏無聲）
	_board_error_layer = Control.new()
	_board_error_layer.visible = false
	_board_error_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board_error_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(_board_error_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.06, 0.04, 0.92)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board_error_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board_error_layer.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	_board_error_label = Label.new()
	_board_error_label.text = "立體棋盤載入失敗，請重整或改用桌面版。"
	_board_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_board_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_board_error_label.custom_minimum_size = Vector2(420, 0)
	_board_error_label.add_theme_font_size_override("font_size", 18)
	_board_error_label.add_theme_color_override("font_color", MangqiArtTheme.WARN)
	box.add_child(_board_error_label)
	var back := Button.new()
	back.text = "回主畫面"
	back.custom_minimum_size = Vector2(160, 44)
	back.pressed.connect(_on_board_error_back_home)
	box.add_child(back)
	MangqiArtTheme.apply_outline_button(back, true)

func _check_board_init_after_ready() -> void:
	if _board == null:
		return
	if not _board.board_init_ok:
		_on_board_init_failed(_board.board_init_error_zh)

func _on_board_init_failed(message_zh: String) -> void:
	_show_board_load_error(message_zh)

func _show_board_load_error(message_zh: String) -> void:
	_board_load_failed = true
	var msg := message_zh.strip_edges()
	if msg.is_empty():
		msg = "立體棋盤載入失敗，請重整或改用桌面版。"
	if _status:
		_status.text = msg
	if _board_error_label:
		_board_error_label.text = msg
	if _board_error_layer:
		_board_error_layer.visible = true
		_board_error_layer.move_to_front()
	if _board:
		_board.visible = false
	if _action_row:
		_action_row.modulate = Color(1, 1, 1, 0.35)

func _on_board_error_back_home() -> void:
	request_home.emit()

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
	if session == null or not session.is_finished():
		return ""
	var o: int = session.rules.outcome if session.rules else -1
	if o == MangqiWinCondition.Outcome.DRAW:
		return "draw"
	var human_won := (o == MangqiWinCondition.Outcome.RED_WIN and session.human_color == MangqiPiece.ColorSide.RED) 		or (o == MangqiWinCondition.Outcome.BLACK_WIN and session.human_color == MangqiPiece.ColorSide.BLACK)
	if o in [MangqiWinCondition.Outcome.RED_WIN, MangqiWinCondition.Outcome.BLACK_WIN]:
		return "win" if human_won else "loss"
	return "draw"


func _on_end_overlay_closed() -> void:
	if tournament_match:
		tournament_closed.emit()


func _allow_end_rematch() -> bool:
	return not tournament_match


func _on_new_game() -> void:
	# Reuse already-chosen character and difficulty; do not return to school.
	if tournament_match:
		return
	_overlay.visible = false
	_start_new()

func _on_resign() -> void:
	if session == null or session.is_finished():
		return
	_pause_for_dialog()
	if _resign_confirm:
		_resign_confirm.prompt(MangqiUx16Ui.RESIGN_CONFIRM)


func _on_resign_confirmed() -> void:
	if session == null or session.is_finished():
		return
	session.resign_human()
	_refresh_hud()
	_show_end_if_needed()

func _on_flip_selected() -> void:
	# Compat: never commit from action-row — open choice popup only.
	if _selected.x < 0:
		return
	var same: Array = _same_cell_options(_selected.x, _selected.y)
	if same.size() >= 1:
		_show_choice_popup(_selected, same)

func _on_cell(x: int, y: int) -> void:
	if _ui_paused:
		return
	if session == null or session.is_finished():
		return
	if not session.is_human_turn():
		return
	var cell := Vector2i(x, y)
	if _selected.x >= 0:
		# Same cell / target: select only — never auto-commit; must use choice popup.
		if cell == _selected:
			var same: Array = _same_cell_options(x, y)
			if same.size() >= 1:
				_show_choice_popup(cell, same)
				return
			_clear_selection()
			return
		var options: Array = _moves_to(_selected.x, _selected.y, x, y)
		if options.size() >= 1:
			# Even a single legal move still needs 移動／吃／取消 confirmation.
			_show_choice_popup(cell, options)
			return
	# Select this cell if it has a usable top.
	var top: MangqiPiece = session.rules.board.top_at(x, y)
	if top == null:
		_clear_selection()
		return
	_hide_choice_popup()
	_selected = cell
	_board.set_selected(_selected)
	_update_action_for_selection()
	_refresh_hud()

func _update_action_for_selection() -> void:
	var targets: Array = []
	_flip_btn.visible = false  # flip only in choice popup
	_hide_choice_popup()
	if _selected.x < 0:
		_board.set_highlights([])
		return
	for m in session.rules.get_legal_moves():
		var mv := m as MangqiStackMove
		if mv.from_x == _selected.x and mv.from_y == _selected.y and not mv.is_flip():
			var t := Vector2i(mv.to_x, mv.to_y)
			# Highlight adjacent targets; same-cell VCAPTURE via re-click / popup
			if t != _selected and t not in targets:
				targets.append(t)
			elif mv.kind == MangqiStackMove.Kind.VCAPTURE and t not in targets:
				targets.append(t)
	_board.set_highlights(targets)
	# Dark top (or same-cell-only): open choice popup with 翻棋／吃／取消
	var same: Array = _same_cell_options(_selected.x, _selected.y)
	var has_adj := false
	for t in targets:
		if t != _selected:
			has_adj = true
			break
	if same.size() >= 1 and not has_adj:
		_show_choice_popup(_selected, same)

func _same_cell_options(x: int, y: int) -> Array:
	var out: Array = []
	var flip := MangqiStackMove.new(MangqiStackMove.Kind.FLIP, x, y, x, y)
	if session.rules.is_legal(flip):
		out.append(flip)
	var vcap := MangqiStackMove.new(MangqiStackMove.Kind.VCAPTURE, x, y, x, y)
	if session.rules.is_legal(vcap):
		out.append(vcap)
	return out

func _moves_to(fx: int, fy: int, tx: int, ty: int) -> Array:
	var out: Array = []
	for m in session.rules.get_legal_moves():
		var mv := m as MangqiStackMove
		if mv.from_x == fx and mv.from_y == fy and mv.to_x == tx and mv.to_y == ty 				and not mv.is_flip() and mv.kind != MangqiStackMove.Kind.VCAPTURE:
			out.append(mv)
	return out

func _build_choice_popup() -> void:
	_choice_panel = PanelContainer.new()
	_choice_panel.visible = false
	_choice_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_choice_panel.z_index = 80
	# Transparent host — compact cream buttons; right safe area.
	var host := StyleBoxFlat.new()
	host.bg_color = Color(0, 0, 0, 0)
	host.content_margin_left = 0
	host.content_margin_right = 0
	host.content_margin_top = 0
	host.content_margin_bottom = 0
	_choice_panel.add_theme_stylebox_override("panel", host)
	_choice_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_choice_panel.offset_left = -330
	_choice_panel.offset_right = -12
	_choice_panel.offset_top = -180
	_choice_panel.offset_bottom = 180
	add_child(_choice_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", UI_BTN_GAP)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_choice_panel.add_child(vbox)

	_choice_flip_btn = _make_art_action_btn("翻棋")
	_choice_flip_btn.pressed.connect(_on_choice_flip)
	vbox.add_child(_choice_flip_btn)

	_choice_move_btn = _make_art_action_btn("移動")
	_choice_move_btn.pressed.connect(_on_choice_step)
	vbox.add_child(_choice_move_btn)

	_choice_eat_btn = _make_art_action_btn("吃")
	_choice_eat_btn.pressed.connect(_on_choice_capture)
	vbox.add_child(_choice_eat_btn)

	_choice_cancel_btn = _make_art_action_btn("取消")
	_choice_cancel_btn.pressed.connect(_on_choice_cancel)
	vbox.add_child(_choice_cancel_btn)
	_capture_choice_btn = _choice_eat_btn
	_step_choice_btn = _choice_move_btn
	_vcapture_btn = _choice_eat_btn

func _make_art_action_btn(label: String) -> Button:
	# Prebaked full-rounded PNG (no NinePatch). Fallback StyleBoxFlat if missing.
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = UI_BTN_SIZE
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_color", UI_TEXT)
	b.add_theme_color_override("font_hover_color", UI_TEXT)
	b.add_theme_color_override("font_pressed_color", UI_TEXT)
	b.add_theme_color_override("font_disabled_color", Color(UI_TEXT.r, UI_TEXT.g, UI_TEXT.b, 0.45))
	b.add_theme_color_override("font_focus_color", UI_TEXT)
	_apply_btn_face(b, UI_PLATE, true)
	return b

func _apply_btn_face(b: Button, path: String, show_runtime_text: bool) -> void:
	var normal := _stylebox_full_png(path)
	if normal == null:
		normal = _fallback_pill(false)
		show_runtime_text = true
	var pressed := _fallback_pill(true)
	var hover := normal.duplicate() if normal is StyleBoxFlat else normal
	if normal is StyleBoxFlat:
		hover = _fallback_pill(false)
		hover.bg_color = Color("#F5ECD8")
		hover.bg_color.a = 0.98
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", normal)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# Labeled prebakes already contain glyphs — hide duplicate runtime text.
	if show_runtime_text:
		b.add_theme_color_override("font_color", UI_TEXT)
		b.add_theme_color_override("font_hover_color", UI_TEXT)
		b.add_theme_color_override("font_pressed_color", UI_TEXT)
		b.add_theme_color_override("font_focus_color", UI_TEXT)
	else:
		var invis := Color(0, 0, 0, 0)
		b.add_theme_color_override("font_color", invis)
		b.add_theme_color_override("font_hover_color", invis)
		b.add_theme_color_override("font_pressed_color", invis)
		b.add_theme_color_override("font_focus_color", invis)

func _stylebox_full_png(path: String) -> StyleBox:
	# Stretch whole texture — texture_margin 0 so no NinePatch seams/notches.
	var tex: Texture2D = null
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img := Image.new()
		if img.load(abs_path) == OK:
			tex = ImageTexture.create_from_image(img)
	if tex == null:
		tex = load(path) as Texture2D
	if tex == null:
		return null
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 0
	sb.texture_margin_right = 0
	sb.texture_margin_top = 0
	sb.texture_margin_bottom = 0
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb

func _fallback_pill(pressed: bool) -> StyleBoxFlat:
	# Compact cream frame: #FFF8E7 / #634033 / radius 34 / border 2 (≈65% prior)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#EAD9BE") if pressed else Color("#FFF8E7")
	st.bg_color.a = 0.98
	st.corner_radius_top_left = 34
	st.corner_radius_top_right = 34
	st.corner_radius_bottom_left = 34
	st.corner_radius_bottom_right = 34
	st.border_width_left = 2
	st.border_width_right = 2
	st.border_width_top = 2
	st.border_width_bottom = 2
	st.border_color = Color("#634033")
	st.content_margin_left = 16
	st.content_margin_right = 16
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	return st

func _show_choice_popup(to: Vector2i, options: Array) -> void:
	_pending_choice_to = to
	_pending_flip = null
	_pending_move = null
	_pending_eat = null
	for m in options:
		var om := m as MangqiStackMove
		if om == null:
			continue
		if om.kind == MangqiStackMove.Kind.FLIP:
			_pending_flip = om
		elif om.kind == MangqiStackMove.Kind.CAPTURE or om.kind == MangqiStackMove.Kind.VCAPTURE:
			_pending_eat = om
		elif om.kind == MangqiStackMove.Kind.STEP or om.kind == MangqiStackMove.Kind.DESCEND:
			_pending_move = om
	_choice_flip_btn.visible = _pending_flip != null
	_choice_move_btn.visible = _pending_move != null
	_choice_eat_btn.visible = _pending_eat != null
	_choice_cancel_btn.visible = true
	_choice_cancel_btn.disabled = false
	# Faces: prefer prebaked labeled PNGs (smooth continuous border). Keep .text for logic/shots.
	_choice_flip_btn.text = "翻棋"
	_apply_btn_face(_choice_flip_btn, UI_FLIP, false)
	# t620：敵明 STEP →「踏」；踏己／下降仍「移動」。
	var step_label := "移動"
	var step_use_plate := false
	if _pending_move != null and _pending_move.kind == MangqiStackMove.Kind.STEP and session != null and session.rules != null:
		var dest_top: MangqiPiece = session.rules.board.top_at(_pending_choice_to.x, _pending_choice_to.y)
		var src_top: MangqiPiece = session.rules.board.top_at(_selected.x, _selected.y)
		if (
			dest_top != null and dest_top.is_revealed and src_top != null and src_top.is_revealed
			and int(dest_top.color) != int(src_top.color)
		):
			step_label = "踏"
			step_use_plate = true
	_choice_move_btn.text = step_label
	if step_use_plate and FileAccess.file_exists(ProjectSettings.globalize_path(UI_PLATE)):
		_apply_btn_face(_choice_move_btn, UI_PLATE, true)
	else:
		_apply_btn_face(_choice_move_btn, UI_MOVE, false)
	_choice_cancel_btn.text = "取消"
	_apply_btn_face(_choice_cancel_btn, UI_CANCEL, false)
	if _pending_eat != null and _pending_eat.kind == MangqiStackMove.Kind.VCAPTURE:
		var below: MangqiPiece = session.rules.board.piece_below_top(_selected.x, _selected.y)
		var nm := below.display_name() if below != null else "?"
		_choice_eat_btn.text = "吃 （%s）" % nm
		var eat_path: String = UI_EAT_BY_NAME.get(nm, "")
		if eat_path != "" and FileAccess.file_exists(ProjectSettings.globalize_path(eat_path)):
			_apply_btn_face(_choice_eat_btn, eat_path, false)
		elif FileAccess.file_exists(ProjectSettings.globalize_path(UI_PLATE)):
			_apply_btn_face(_choice_eat_btn, UI_PLATE, true)
		else:
			_apply_btn_face(_choice_eat_btn, UI_EAT, true)
	elif _pending_eat != null:
		_choice_eat_btn.text = "吃"
		_apply_btn_face(_choice_eat_btn, UI_EAT, false)
	else:
		_choice_eat_btn.text = "吃"
		_apply_btn_face(_choice_eat_btn, UI_EAT, false)
	# Only keep the chosen target cell green; clear other legal-move greens.
	_board.set_highlights([to])
	_choice_panel.visible = true
	# Action buttons stay; do not show the teaching「請選擇：」sentence.

func _on_choice_flip() -> void:
	if _pending_flip == null:
		return
	_try_move(_pending_flip)

func _on_choice_capture() -> void:
	if _pending_eat == null:
		return
	_try_move(_pending_eat)

func _on_choice_step() -> void:
	if _pending_move == null:
		return
	_try_move(_pending_move)

func _on_choice_cancel() -> void:
	# Clear piece + target highlights / selection fully → unselected.
	_clear_selection()
	_refresh_hud()
	_status.text = "已取消"

func _hide_choice_popup() -> void:
	_pending_choice_to = Vector2i(-1, -1)
	_pending_flip = null
	_pending_move = null
	_pending_eat = null
	if _choice_panel != null:
		_choice_panel.visible = false
	if _choice_flip_btn != null:
		_choice_flip_btn.visible = false
	if _choice_move_btn != null:
		_choice_move_btn.visible = false
	if _choice_eat_btn != null:
		_choice_eat_btn.visible = false

func _hide_choice_buttons() -> void:
	# Compat alias for older shot scripts
	_hide_choice_popup()

func _try_move(mv: MangqiStackMove) -> void:
	if not session.try_player_move(mv):
		_status.text = session.rules.last_message
		return
	_clear_selection()
	_board.set_board(session.rules.board)
	_refresh_hud()
	_show_end_if_needed()
	_schedule_ai_if_needed()

func _clear_selection() -> void:
	_selected = Vector2i(-1, -1)
	_board.set_selected(_selected)
	_board.set_highlights([])
	_flip_btn.visible = false
	_hide_choice_popup()

func _schedule_ai_if_needed() -> void:
	if _ui_paused:
		return
	if session == null or session.is_finished():
		return
	if session.mode != MangqiStackSession.Mode.PVAI:
		return
	if session.is_human_turn():
		return
	_ai_timer.start()

func _do_ai_move() -> void:
	if _ui_paused:
		return
	if session == null or session.is_finished():
		return
	if session.is_human_turn():
		return
	session.do_ai_move()
	_board.set_board(session.rules.board)
	_refresh_hud()
	_show_end_if_needed()
	_schedule_ai_if_needed()

func _refresh_hud() -> void:
	if session == null or session.rules == null:
		return
	var r := session.rules
	var mode_txt := "玩家vs玩家" if session.mode == MangqiStackSession.Mode.HOTSEAT else "vs 電腦"
	if not r.color_assigned:
		_turn.text = mode_txt
	else:
		var side := "紅" if r.side_to_move == MangqiPiece.ColorSide.RED else "黑"
		var you := ""
		if session.mode == MangqiStackSession.Mode.PVAI:
			you = "（你）" if r.side_to_move == session.human_color else "（電腦）"
		_turn.text = "%s方行棋%s · %s" % [side, you, mode_txt]
		_cache_left_color_if_needed()
	if _status:
		_status.text = r.last_message
	_apply_peek_mark()
	_refresh_skill_ui()
	_refresh_busts()
	_refresh_seat_chrome()
	if _board:
		_board.refresh()

func _apply_peek_mark() -> void:
	if _board == null or session == null or session.skills == null:
		return
	var mark := Vector2i(-1, -1)
	if session.skills.peeked_cell is Vector2i:
		mark = session.skills.peeked_cell
		# Clear mark if that cell no longer has a hidden chariot
		var st: Array = session.rules.board.stack_at(mark.x, mark.y)
		var still := false
		for p in st:
			var piece := p as MangqiPiece
			if piece != null and piece.is_on_board and not piece.is_revealed and piece.type == MangqiPiece.Type.CHARIOT:
				still = true
				break
		if not still:
			session.skills.peeked_cell = null
			mark = Vector2i(-1, -1)
	_board.set_peek_mark(mark)

func _refresh_busts() -> void:
	# Seat chrome now owns the circular busts; keep this as a thin alias.
	_refresh_seat_chrome()


func _refresh_skill_ui() -> void:
	if session == null or session.skills == null:
		return
	var sid: int = session.selected_character_id
	var e: Dictionary = MangqiCornerCast.entry(sid)
	if _cast_chip:
		_cast_chip.text = "投能：%s" % str(e["name"])
	# Compat nodes (hidden parent): keep the exact smoke contract.
	if _skill_btn != null and _skill_disabled_label != null:
		_skill_btn.visible = false
		_skill_btn.disabled = true
		_skill_disabled_label.visible = false
		match sid:
			MangqiCornerCast.Id.AJI:
				_skill_btn.visible = true
				_skill_btn.text = "窺車"
				_skill_btn.disabled = (session.skills.peek_uses_left <= 0) or session.is_finished() or not session.has_started
			MangqiCornerCast.Id.LETIAN:
				_skill_disabled_label.visible = true
				_skill_disabled_label.text = LABEL_LETIAN_DISABLED
			MangqiCornerCast.Id.LONGGE:
				_skill_disabled_label.visible = true
				_skill_disabled_label.text = LABEL_LONGGE_DISABLED
			_:
				pass
	# Visible classic skill row: labels only, no peek-count suffix. Do not newly enable 樂天／回棋.
	_apply_visible_skill_button(_skill_btn_left, sid, true)
	var right_id := -1
	if session.mode == MangqiStackSession.Mode.HOTSEAT and MangqiCornerCast.is_valid_id(_pending_character_b_id):
		right_id = _pending_character_b_id
	_apply_visible_skill_button(_skill_btn_right, right_id, false)

func _on_skill_pressed() -> void:
	if session == null or session.skills == null or session.is_finished():
		return
	if session.selected_character_id != MangqiCornerCast.Id.AJI:
		return
	var result: Dictionary = session.try_peek_stack_hidden_chariot()
	var msg: String = str(result.get("message", result.get("reason", "")))
	if msg != "":
		_status.text = msg
	_refresh_skill_ui()
	_apply_peek_mark()
	_board.refresh()

func _show_end_if_needed() -> void:
	if session == null or not session.is_finished():
		return
	_stop_clock()
	_opaque_end_overlay_if_tournament()
	session._settle_elo_if_needed()
	_apply_stack_settlement_once()
	var o: int = session.rules.outcome
	var title := "對局結束"
	var kind: int = MangqiEndOverlay.Kind.PVP_WIN
	if o == MangqiWinCondition.Outcome.DRAW:
		title = "和棋"
		kind = MangqiEndOverlay.Kind.DRAW
	elif session.mode == MangqiStackSession.Mode.HOTSEAT:
		title = "紅方勝" if o == MangqiWinCondition.Outcome.RED_WIN else "黑方勝"
		kind = MangqiEndOverlay.Kind.PVP_WIN
	else:
		var human_won := (o == MangqiWinCondition.Outcome.RED_WIN and session.human_color == MangqiPiece.ColorSide.RED) \
			or (o == MangqiWinCondition.Outcome.BLACK_WIN and session.human_color == MangqiPiece.ColorSide.BLACK)
		title = "你贏了" if human_won else "你輸了"
		kind = MangqiEndOverlay.Kind.WIN if human_won else MangqiEndOverlay.Kind.LOSS
	var sub := _stack_elo_subtext()
	if sub == "":
		sub = session.rules.last_message
	_overlay.show_result(kind as MangqiEndOverlay.Kind, title, sub, _allow_end_rematch())

func _stack_elo_subtext() -> String:
	# 2026-11-14: 結束畫面不再顯示積分／Elo 增減。
	return ""

func _apply_stack_settlement_once() -> void:
	# 2026-11-14: 不再 settle／寫回積分。
	if _settlement_applied:
		return
	_settlement_applied = true
	match_settled.emit(null)


func _hud_scale() -> float:
	return MangqiClassicHudChrome.hud_scale(size)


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
		_bust_left = bust
	else:
		_avatar_right_frame = frame
		_avatar_right = bust
		_bust_right = bust
	col.add_child(head)

	var name_lbl := Label.new()
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.text = "—"
	col.add_child(name_lbl)
	if is_left:
		_name_left = name_lbl
	else:
		_name_right = name_lbl
	# No captured tray this round (classic tray v7 must stay untouched).
	return col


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


func _cache_left_color_if_needed() -> void:
	if session == null or session.rules == null or not session.rules.color_assigned:
		return
	if _left_color_cached >= 0:
		return
	# First flip is always by the left column; after _after_ply, side_to_move is the opponent.
	if session.mode == MangqiStackSession.Mode.PVAI and (session.human_color == MangqiPiece.ColorSide.RED or session.human_color == MangqiPiece.ColorSide.BLACK):
		# human_color is only set after ply 1 in PVAI.
		if session.rules.plies_played >= 1:
			_left_color_cached = int(session.human_color)
		return
	if session.rules.plies_played >= 1:
		if session.rules.side_to_move == MangqiPiece.ColorSide.RED:
			_left_color_cached = int(MangqiPiece.ColorSide.BLACK)
		else:
			_left_color_cached = int(MangqiPiece.ColorSide.RED)


func _left_color() -> int:
	if session == null or session.rules == null or not session.rules.color_assigned:
		return -1
	if session.mode == MangqiStackSession.Mode.PVAI and session.rules.plies_played >= 1:
		return int(session.human_color)
	return _left_color_cached


func _right_color() -> int:
	var lc := _left_color()
	if lc < 0:
		return -1
	if lc == int(MangqiPiece.ColorSide.RED):
		return int(MangqiPiece.ColorSide.BLACK)
	return int(MangqiPiece.ColorSide.RED)


func _action_color_for_side(is_left: bool) -> int:
	if session == null or session.rules == null or not session.rules.color_assigned:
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
	# Stay inside the window; never slide back over the bust ring.
	var local: Vector2 = pos - global_position
	local.x = clampf(local.x, 4.0, size.x - act - 4.0)
	local.y = clampf(local.y, 4.0, size.y - act - 4.0)
	var ring := fr.grow(6.0)
	var tentative := Rect2(global_position + local, Vector2(act, act))
	if tentative.intersects(ring):
		var max_d := act
		if is_left:
			max_d = maxf(48.0, size.x - (fr.position.x + fr.size.x + gap - global_position.x) - 4.0)
		else:
			max_d = maxf(48.0, (fr.position.x - gap - global_position.x) - 4.0)
		act = minf(act, max_d)
		if is_left:
			local = Vector2(fr.position.x + fr.size.x + gap, fr.position.y + (fr.size.y - act) * 0.5) - global_position
		else:
			local = Vector2(fr.position.x - gap - act, fr.position.y + (fr.size.y - act) * 0.5) - global_position
	badge.position = local
	badge.size = Vector2(act, act)
	if plate:
		plate.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_inside_tree() and _resign_btn != null:
		_apply_classic_hud_metrics()


func _refresh_seat_chrome() -> void:
	if session == null:
		return
	var id_a: int = _pending_character_id
	if _name_left:
		_name_left.text = MangqiCornerCast.display_name(id_a)
	_apply_avatar(_avatar_left, _avatar_left_frame, id_a, true)

	if session.mode == MangqiStackSession.Mode.HOTSEAT and MangqiCornerCast.is_valid_id(_pending_character_b_id):
		if _name_right:
			_name_right.text = MangqiCornerCast.display_name(_pending_character_b_id)
		_apply_avatar(_avatar_right, _avatar_right_frame, _pending_character_b_id, true)
	elif session.mode == MangqiStackSession.Mode.PVAI:
		if tournament_match and _tournament_opp_at(0) != "":
			var oid := _tournament_opp_at(0)
			if _name_right:
				_name_right.text = MangqiTournamentOpponents.display_name(oid)
			_apply_tournament_avatar(_avatar_right, _avatar_right_frame, oid)
		else:
			if _name_right:
				_name_right.text = MangqiUx16Ui.COMPUTER_LABEL
			_apply_ai_avatar(_avatar_right, _avatar_right_frame)
	else:
		if _name_right:
			_name_right.text = "—"
		_apply_avatar(_avatar_right, _avatar_right_frame, -1, false)

	var act_left := false
	var act_right := false
	if session.has_started and not session.is_finished():
		if not session.rules.color_assigned:
			if session.mode == MangqiStackSession.Mode.PVAI:
				act_left = session.is_human_turn()
				act_right = not act_left
			else:
				act_left = true
		else:
			var side: int = int(session.rules.side_to_move)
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


func _apply_visible_skill_button(btn: Button, char_id: int, is_left: bool) -> void:
	if btn == null:
		return
	btn.visible = true
	if not MangqiCornerCast.is_valid_id(char_id):
		btn.text = MangqiClassicHudChrome.AI_SKILL_HIDDEN_LABEL
		btn.disabled = true
		return
	btn.text = MangqiClassicHudChrome.classic_skill_label(char_id)
	# 棋力／強運 are passive; 回棋 stays disabled this round; only 窺車 is clickable.
	var can_peek := (
		char_id == MangqiCornerCast.Id.AJI
		and session != null
		and session.skills != null
		and session.skills.peek_uses_left > 0
		and session.has_started
		and not session.is_finished()
		and (is_left or session.mode == MangqiStackSession.Mode.HOTSEAT)
	)
	btn.disabled = not can_peek


func _on_visible_skill_pressed(is_left: bool) -> void:
	if not is_left and session != null and session.mode != MangqiStackSession.Mode.HOTSEAT:
		return
	var sid: int = _pending_character_id if is_left else _pending_character_b_id
	if sid != MangqiCornerCast.Id.AJI:
		return
	_on_skill_pressed()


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
	if _clock_running and _clock_start_msec > 0:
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
	if session != null and not session.is_finished():
		_ui_paused = false
		if _clock_paused_by_dialog:
			_resume_clock()
		_clock_paused_by_dialog = false
		_schedule_ai_if_needed()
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


func _refresh_clock_label() -> void:
	if _clock_label == null:
		return
	_clock_label.text = MangqiClassicHudChrome.format_clock(elapsed_seconds())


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
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	var title := Label.new()
	title.text = "立體盲棋規則"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MangqiClassicHudChrome.apply_ui_font(title)
	box.add_child(title)
	var body := Label.new()
	body.text = "4×4 盤，同格可疊子。點選格子翻開、移動或吃子。技能以現有規則為準；樂天與回棋本模式暫不可用。"
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(480, 0)
	MangqiClassicHudChrome.apply_ui_font(body)
	box.add_child(body)
	var close := Button.new()
	close.text = "關閉"
	close.pressed.connect(_close_rules)
	MangqiArtTheme.apply_outline_button(close, true)
	box.add_child(close)


func _on_options_pressed() -> void:
	if _options_layer != null and _options_layer.visible:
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
	_options_panel.reset_size()
	var min_sz: Vector2 = _options_panel.get_combined_minimum_size()
	if min_sz.x < 160.0:
		min_sz.x = 176.0
	var btn_r: Rect2 = _options_btn.get_global_rect()
	var x: float = btn_r.position.x + btn_r.size.x - min_sz.x
	var y: float = btn_r.position.y + btn_r.size.y + 4.0
	x = maxf(8.0, x)
	_options_panel.position = Vector2(x, y) - global_position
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
	if tournament_match and session != null and not session.is_finished():
		_pause_for_dialog()
		if _return_confirm:
			_return_confirm.prompt(MangqiUx16Ui.RETURN_CONFIRM)
		return
	request_home.emit()
