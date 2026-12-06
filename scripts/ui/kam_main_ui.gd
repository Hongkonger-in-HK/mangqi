## 冚棋（測試版）對局 UI：經典雙欄 HUD + Jacky 淺木圓角象棋盤 + 經典隸書棋。
## 技能／投能維持禁用；開局行動鍵用當前行棋方紅／黑，不用未分色藍鍵。
extends Control

signal match_settled(new_rating)
signal request_home
signal tournament_closed

const NO_CAST_TEXT := "本模式不可用技能。"
const RULES_TITLE := "冚棋規則"
const RULES_BODY := "標準象棋盤 9 路 × 10 橫，子落交叉點。開局將／帥已明，其餘暗子按所在位置的假定身份走，走完即揭真身。明相／象可過河，明仕／士可離宮；將／帥仍限九宮。被將軍須解將；將死或困斃則負。盲吃對對手不揭真身，托盤以暗背顯示。連續 40 步無吃自動和。本模式不可用技能或投能。"

var session: MangqiKamSession
var accounts: MangqiAccountService = null
var player_b_username: String = ""
var _settlement_applied: bool = false

var _status: Label
var _turn: Label
var _hint: Label
var _no_cast_label: Label
var _warn: Label
var _tray_left
var _tray_right
var _board: MangqiKamBoardView
var _overlay: MangqiEndOverlay
var _selected: Vector2i = Vector2i(-1, -1)
var _ai_timer: Timer
var _locked_mode: MangqiKamSession.Mode = MangqiKamSession.Mode.PVAI
var _locked_level: MangqiKamSession.AiLevel = MangqiKamSession.AiLevel.HARD
var _display_character_id: int = -1
var _display_character_b_id: int = -1
var _bust_left: TextureRect
var _bust_right: TextureRect

# Classic two-column HUD (Jacky 2026-11-21).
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
var _options_btn: Button
var _clock_label: Label
var _skill_bar: PanelContainer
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

func _ready() -> void:
	MangqiArtTheme.ensure_ui_font()
	session = MangqiKamSession.new()
	_build_ui()

func configure_accounts(svc: MangqiAccountService, pvp_black_user: String = "") -> void:
	accounts = svc
	if pvp_black_user != "":
		player_b_username = pvp_black_user


## Display-only student busts. Does not call session skill configure (冚棋不可用技能).
func configure_display_characters(id_a: int, id_b: int = -1) -> void:
	_display_character_id = id_a if MangqiCornerCast.is_valid_id(id_a) else -1
	if MangqiCornerCast.is_valid_id(id_b) and id_b != _display_character_id:
		_display_character_b_id = id_b
	else:
		_display_character_b_id = -1
	_refresh_busts()

func start_configured_match(match_mode: MangqiKamSession.Mode, level: MangqiKamSession.AiLevel = MangqiKamSession.AiLevel.HARD, pvp_black_user: String = "") -> void:
	if pvp_black_user != "":
		player_b_username = pvp_black_user
	_locked_mode = match_mode
	_locked_level = level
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

	_options_btn = Button.new()
	_options_btn.text = "選項"
	_options_btn.custom_minimum_size = Vector2(148, 56)
	_options_btn.pressed.connect(_on_options_pressed)
	top.add_child(_options_btn)

	_clock_label = Label.new()
	_clock_label.text = "00:00"
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_clock_label)

	# Hidden compat labels (older smoke / shot scripts). Not in the center
	# VBox, so they cannot steal height from the portrait board.
	_turn = Label.new()
	_turn.visible = false
	add_child(_turn)
	_status = Label.new()
	_status.visible = false
	_status.clip_text = true
	add_child(_status)
	_hint = Label.new()
	_hint.text = ""
	_hint.visible = false
	add_child(_hint)

	_tour_hud = Label.new()
	_tour_hud.visible = false
	MangqiUx16Ui.apply_tour_hud_label(_tour_hud)
	center.add_child(_tour_hud)

	_warn = Label.new()
	_warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warn.visible = false
	_warn.add_theme_color_override("font_color", MangqiArtTheme.WARN)
	center.add_child(_warn)

	_board = MangqiKamBoardView.new()
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.clip_contents = false
	_board.cell_clicked.connect(_on_cell)
	center.add_child(_board)
	center.clip_contents = false

	# 冚棋禁用投能：可見標明放左側欄，不佔中央直向空間、不建可用技能鈕。
	_skill_bar = PanelContainer.new()
	_skill_bar.visible = false
	_skill_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_skill_bar)

	_side_right = _make_side_column(false)
	root.add_child(_side_right)

	_ai_timer = Timer.new()
	_ai_timer.one_shot = true
	_ai_timer.wait_time = 0.35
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
	_settlement_applied = false
	session.start(_locked_mode, _locked_level)
	_wire_elo()
	_board.set_board(session.rules.board)
	_board.set_selected(_selected)
	_board.set_highlights([])
	_start_clock()
	_refresh_hud()
	_schedule_ai_if_needed()

func _wire_elo() -> void:
	var rating := MangqiEloCalculator.STARTING_RATING
	var uname := ""
	if accounts != null and accounts.is_logged_in():
		rating = int(accounts.current_player["rating"])
		uname = str(accounts.current_player["username"])
	session.player_a_username = uname
	session.red_display_name = uname if uname != "" else "紅方"
	session.red_rating = rating
	session.player_b_username = ""
	session.black_display_name = "黑方"
	session.elo_enabled = false
	if session.mode == MangqiKamSession.Mode.HOTSEAT:
		var black_r := MangqiEloCalculator.STARTING_RATING
		if player_b_username != "" and accounts != null:
			var br = accounts.try_get_rating(player_b_username)
			if br != null:
				black_r = int(br)
				session.black_display_name = player_b_username
				session.player_b_username = player_b_username
		session.configure_ratings(rating, black_r)
		session.elo_enabled = (uname != "" and session.player_b_username != "")
	else:
		session.black_display_name = MangqiUx16Ui.COMPUTER_LABEL
		session.configure_ratings(rating)
		session.elo_enabled = (uname != "")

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
	var human_won := (o == MangqiWinCondition.Outcome.RED_WIN and session.human_color == MangqiKamPiece.ColorSide.RED) 		or (o == MangqiWinCondition.Outcome.BLACK_WIN and session.human_color == MangqiKamPiece.ColorSide.BLACK)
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
	if _overlay:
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

func _on_cell(x: int, y: int) -> void:
	if _ui_paused:
		return
	if session == null or session.is_finished():
		return
	if not session.is_human_turn():
		return
	var cell := Vector2i(x, y)
	if _selected.x >= 0:
		if cell == _selected:
			_clear_selection()
			return
		var mv := MangqiKamMove.new(_selected.x, _selected.y, x, y)
		if session.rules.is_legal(mv):
			_try_move(mv)
			return
		# Select another own piece?
	var p: MangqiKamPiece = session.rules.board.get_piece(x, y)
	if p == null or p.color != session.rules.side_to_move:
		_clear_selection()
		return
	if session.mode == MangqiKamSession.Mode.PVAI and p.color != session.human_color:
		_clear_selection()
		return
	_selected = cell
	_board.set_selected(_selected)
	_update_highlights()
	_refresh_hud()

func _update_highlights() -> void:
	var targets: Array = []
	if _selected.x < 0:
		_board.set_highlights([])
		return
	for m in session.rules.get_legal_moves():
		var mv: MangqiKamMove = m
		if mv.from_x == _selected.x and mv.from_y == _selected.y:
			targets.append(Vector2i(mv.to_x, mv.to_y))
	_board.set_highlights(targets)

func _try_move(mv: MangqiKamMove) -> void:
	if not session.try_player_move(mv):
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

func _schedule_ai_if_needed() -> void:
	if _ui_paused:
		return
	if session == null or session.is_finished():
		return
	if session.mode != MangqiKamSession.Mode.PVAI:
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

func _refresh_busts() -> void:
	_refresh_seat_chrome()

func _refresh_hud() -> void:
	if session == null or session.rules == null:
		return
	var r := session.rules
	var mode_txt := "玩家vs玩家" if session.mode == MangqiKamSession.Mode.HOTSEAT else "vs 電腦"
	var side := "紅" if r.side_to_move == MangqiKamPiece.ColorSide.RED else "黑"
	var you := ""
	if session.mode == MangqiKamSession.Mode.PVAI:
		you = "（你）" if r.side_to_move == session.human_color else "（電腦）"
	_turn.text = "%s方行棋%s · %s" % [side, you, mode_txt]
	_status.text = r.last_message
	_refresh_seat_chrome()
	var warns: PackedStringArray = []
	if r.check_warning != "":
		warns.append(r.check_warning)
	if r.chase_warning != "":
		warns.append(r.chase_warning)
	if r.no_capture_plies > 0:
		warns.append("無吃子 %d/%d" % [r.no_capture_plies, MangqiKamRules.NO_CAPTURE_DRAW_PLIES])
	if _warn:
		_warn.text = " · ".join(warns)
		_warn.visible = _warn.text != ""
	_sync_kam_trays()
	if _no_cast_label:
		_no_cast_label.text = NO_CAST_TEXT
		_no_cast_label.visible = true
	_board.refresh()

func _show_end_if_needed() -> void:
	if session == null or not session.is_finished():
		return
	session._settle_elo_if_needed()
	_apply_settlement_once()
	_stop_clock()
	_opaque_end_overlay_if_tournament()
	var o: int = session.rules.outcome
	var title := "對局結束"
	var kind: int = MangqiEndOverlay.Kind.PVP_WIN
	if o == MangqiWinCondition.Outcome.DRAW:
		title = "和棋"
		kind = MangqiEndOverlay.Kind.DRAW
	elif session.mode == MangqiKamSession.Mode.HOTSEAT:
		title = "紅方勝" if o == MangqiWinCondition.Outcome.RED_WIN else "黑方勝"
		kind = MangqiEndOverlay.Kind.PVP_WIN
	else:
		var human_won := (o == MangqiWinCondition.Outcome.RED_WIN and session.human_color == MangqiKamPiece.ColorSide.RED) \
			or (o == MangqiWinCondition.Outcome.BLACK_WIN and session.human_color == MangqiKamPiece.ColorSide.BLACK)
		title = "你贏了" if human_won else "你輸了"
		kind = MangqiEndOverlay.Kind.WIN if human_won else MangqiEndOverlay.Kind.LOSS
	var sub := _elo_subtext()
	if sub == "":
		sub = session.rules.last_message
	_overlay.show_result(kind as MangqiEndOverlay.Kind, title, sub, _allow_end_rematch())

func _elo_subtext() -> String:
	# 2026-11-14: 結束畫面不再顯示積分／Elo 增減。
	return ""

func _apply_settlement_once() -> void:
	# 2026-11-14: 不再 settle／寫回積分。
	if _settlement_applied:
		return
	_settlement_applied = true
	match_settled.emit(null)

func _hud_scale() -> float:
	return MangqiClassicHudChrome.hud_scale(size)

func _make_side_column(is_left: bool) -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(200, 0)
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

	# 「本模式不可用技能。」留在左欄名字與托盤之間，不遮頭像圈或托盤。
	if is_left:
		_no_cast_label = Label.new()
		_no_cast_label.name = "KamNoCastHudLabel"
		_no_cast_label.text = NO_CAST_TEXT
		_no_cast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_no_cast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(_no_cast_label)

	# 左右吃子托盤：經典 v7 畫法，冚棋包一層以支援盲吃暗背。
	var tray = load("res://scripts/ui/kam_captured_tray.gd").new()
	tray.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tray.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	col.add_child(tray)
	if is_left:
		_tray_left = tray
	else:
		_tray_right = tray
	return col


func _sync_kam_trays() -> void:
	if _tray_left == null or _tray_right == null or session == null or session.rules == null:
		return
	# 左托盤＝左（紅）吃到的棋；右托盤＝右（黑）吃到的棋。只用公開吃子記錄，不用存活名額反推（避免洩漏盲吃真身）。
	var left_list: Array = []
	var right_list: Array = []
	for cap in session.rules.public_captures:
		if typeof(cap) != TYPE_DICTIONARY:
			continue
		var capturer: int = int(cap.get("side", -1))
		var entry: Dictionary = _tray_entry_from_public_capture(cap)
		if entry.is_empty():
			continue
		if capturer == int(MangqiKamPiece.ColorSide.RED):
			left_list.append(entry)
		elif capturer == int(MangqiKamPiece.ColorSide.BLACK):
			right_list.append(entry)
	_tray_left.set_captured_pieces(left_list)
	_tray_right.set_captured_pieces(right_list)


func _tray_entry_from_public_capture(cap: Dictionary) -> Dictionary:
	var capturer: int = int(cap.get("side", -1))
	var victim_color: int = (
		int(MangqiKamPiece.ColorSide.BLACK)
		if capturer == int(MangqiKamPiece.ColorSide.RED)
		else int(MangqiKamPiece.ColorSide.RED)
	)
	var blind := bool(cap.get("blind", false))
	var label := str(cap.get("label", ""))
	if blind or label == "暗子" or label == "暗":
		# 不讀 private_loss_log、不反推場上存活。畫面只給暗背。
		return {"color": victim_color, "type": 0, "hidden": true}
	var typ: int = _type_from_public_label(label, victim_color)
	if typ < 0:
		return {"color": victim_color, "type": 0, "hidden": true}
	return {"color": victim_color, "type": typ, "hidden": false}


func _type_from_public_label(label: String, victim_color: int) -> int:
	match label:
		"帥", "將":
			return int(MangqiKamPiece.Type.GENERAL)
		"車":
			return int(MangqiKamPiece.Type.CHARIOT)
		"馬":
			return int(MangqiKamPiece.Type.HORSE)
		"炮":
			return int(MangqiKamPiece.Type.CANNON)
		"仕", "士":
			return int(MangqiKamPiece.Type.ADVISOR)
		"相", "象":
			return int(MangqiKamPiece.Type.ELEPHANT)
		"兵", "卒":
			return int(MangqiKamPiece.Type.SOLDIER)
		_:
			return -1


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
	# 開局將／帥已明：預設用該側紅／黑，不要先套未分色藍鍵。
	var col_side: int = _action_color_for_side(is_left)
	art.texture = MangqiClassicHudChrome.action_circle_texture(512, col_side)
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
		MangqiClassicHudChrome.action_label_fill(col_side),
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
	# 直向長盤：略縮頂列，把垂直空間留給完整圓角棋盤。
	if size.y > 1.0 and size.y <= 820.0:
		s = minf(s, 0.72)
	elif size.y > 1.0 and size.y <= 920.0:
		s = minf(s, 0.88)
	var C = MangqiClassicHudChrome
	var bw: int = maxi(3, int(round(float(C.SZ_PILL_BORDER) * s)))
	var top_sz: Vector2 = C.SZ_TOP_BTN * s
	var top_font: int = maxi(20, int(round(float(C.SZ_TOP_BTN_FONT) * s)))
	var top_ol: int = maxi(4, int(round(float(C.SZ_TOP_BTN_OUTLINE) * s)))
	var top_r: int = int(round(top_sz.y * 0.5))
	if _resign_btn:
		_resign_btn.custom_minimum_size = top_sz
		_style_chrome_button(_resign_btn, C.BTN_ART_RESIGN, C.BTN_RESIGN, top_r, top_font, bw, top_ol, true)
	if _options_btn:
		_options_btn.custom_minimum_size = top_sz
		_style_chrome_button(_options_btn, C.BTN_ART_OPTIONS, C.BTN_OPTIONS, top_r, top_font, bw, top_ol, true)
	if _clock_label:
		C.apply_sticker_label(
			_clock_label,
			C.TEXT_FILL_WHITE,
			C.TEXT_OUTLINE,
			maxi(22, int(round(float(C.SZ_CLOCK_FONT) * s * 0.7))),
			maxi(4, int(round(float(C.SZ_CLOCK_OUTLINE) * s)))
		)
	var av: int = maxi(88, int(round(float(C.SZ_AVATAR) * s)))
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
	var name_font: int = maxi(20, int(round(float(C.SZ_NAME_FONT) * s)))
	var name_ol: int = maxi(4, int(round(float(C.SZ_NAME_OUTLINE) * s)))
	for nl in [_name_left, _name_right]:
		C.apply_sticker_label(nl, C.TEXT_FILL_WHITE, C.TEXT_OUTLINE, name_font, name_ol)
	var side_w: float = maxf(float(av + 16), float(C.SZ_SIDE) * s)
	# 兩側欄不可吃掉棋盤所需寬度；直向盤約 0.74 寬高比。
	if size.x > 1.0 and size.y > 1.0:
		var reserved_h := top_sz.y + 36.0 + 28.0
		var board_h := maxf(200.0, size.y - reserved_h)
		var board_w := board_h * (1702.0 / 2299.0)
		var max_side := maxf(120.0, (size.x - 28.0 - board_w) * 0.5)
		side_w = minf(side_w, max_side)
	if _side_left:
		_side_left.custom_minimum_size = Vector2(side_w, 0)
	if _side_right:
		_side_right.custom_minimum_size = Vector2(side_w, 0)
	if _skill_bar:
		var bar_st := C.skill_bar_style(maxf(0.55, s * 0.7))
		_skill_bar.add_theme_stylebox_override("panel", bar_st)
	if _no_cast_label:
		# 文案在暖色背景上，用深色字，不要套白色 sticker。
		_no_cast_label.add_theme_color_override("font_color", C.TEXT_DARK)
		_no_cast_label.add_theme_font_size_override("font_size", maxi(15, int(round(20.0 * s))))
		C.apply_ui_font(_no_cast_label)
	if _warn:
		_warn.add_theme_color_override("font_color", MangqiArtTheme.WARN)
		_warn.add_theme_font_size_override("font_size", maxi(14, int(round(18.0 * s))))
		C.apply_ui_font(_warn)
	var act: int = maxi(80, int(round(float(C.SZ_ACTION) * s)))
	var act_font: int = maxi(20, int(round(float(C.SZ_ACTION_FONT) * s)))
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


func _left_color() -> int:
	return int(MangqiKamPiece.ColorSide.RED)


func _right_color() -> int:
	return int(MangqiKamPiece.ColorSide.BLACK)


func _action_color_for_side(is_left: bool) -> int:
	# 冚棋開局即知紅黑。永遠回傳紅或黑，不要回傳 -1（藍／青鍵）。
	return _left_color() if is_left else _right_color()


func _style_action_badges(act_font: int = -1, act_ol: int = -1) -> void:
	var s: float = _hud_scale()
	if act_font < 0:
		act_font = maxi(20, int(round(float(MangqiClassicHudChrome.SZ_ACTION_FONT) * s)))
	if act_ol < 0:
		act_ol = maxi(4, int(round(float(MangqiClassicHudChrome.SZ_ACTION_OUTLINE) * s)))
	MangqiClassicHudChrome.apply_action_badge_look(_action_left, _action_color_for_side(true), act_font, act_ol)
	MangqiClassicHudChrome.apply_action_badge_look(_action_right, _action_color_for_side(false), act_font, act_ol)


func _place_action_badges() -> void:
	var s: float = _hud_scale()
	if size.y > 1.0 and size.y <= 820.0:
		s = minf(s, 0.72)
	elif size.y > 1.0 and size.y <= 920.0:
		s = minf(s, 0.88)
	var act: float = maxf(80.0, float(MangqiClassicHudChrome.SZ_ACTION) * s)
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
	var id_a: int = _display_character_id
	if _name_left:
		if MangqiCornerCast.is_valid_id(id_a):
			_name_left.text = MangqiCornerCast.display_name(id_a)
		else:
			_name_left.text = "紅方"
	_apply_avatar(_avatar_left, _avatar_left_frame, id_a, MangqiCornerCast.is_valid_id(id_a))

	if session != null and session.mode == MangqiKamSession.Mode.HOTSEAT and MangqiCornerCast.is_valid_id(_display_character_b_id):
		if _name_right:
			_name_right.text = MangqiCornerCast.display_name(_display_character_b_id)
		_apply_avatar(_avatar_right, _avatar_right_frame, _display_character_b_id, true)
	elif session != null and session.mode == MangqiKamSession.Mode.PVAI:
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
	if session != null and session.has_started and not session.is_finished() and session.rules != null:
		var side: int = int(session.rules.side_to_move)
		act_left = side == int(MangqiKamPiece.ColorSide.RED)
		act_right = side == int(MangqiKamPiece.ColorSide.BLACK)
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
	title.text = RULES_TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MangqiClassicHudChrome.apply_ui_font(title)
	box.add_child(title)
	var body := Label.new()
	body.text = RULES_BODY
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
