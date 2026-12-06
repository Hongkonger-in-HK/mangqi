## 任務 C：force_web_guest 下立體可點→開設定→開局→至少一手；投能路徑可 configure。
## Tag: SMOKE_WEB_STACK_OPEN_OK
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_WEB_STACK_OPEN_FAIL ", msg)
	quit(1)

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

func _run() -> void:
	print("SMOKE_WEB_STACK_OPEN_BEGIN")
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	_assert(home_script != null, "load home_ui")
	var home: Control = home_script.new()
	root.add_child(home)
	await process_frame
	await process_frame

	home.force_web_guest = true
	home._apply_web_ui_gates()
	if home.accounts != null:
		home.accounts.logout()
	home._refresh_auth_ui()

	# 入口：可點、測試版
	_assert(home._mode_stack_btn != null, "stack btn")
	_assert(not home._mode_stack_btn.disabled, "stack enabled")
	_assert("測試版" in home._mode_stack_btn.text, "stack label 測試版")
	_assert("即將推出" not in home._mode_stack_btn.text, "not 即將推出")
	_assert(home._mode_stack_btn.tooltip_text == "" or "不開放" not in home._mode_stack_btn.tooltip_text, "tooltip cleared")

	home._open_mode_select_from_cover()
	await process_frame
	home._on_choose_stack_mode()
	await process_frame
	_assert(home._stack_setup_panel != null and home._stack_setup_panel.visible, "stack setup open")

	# 訪客 PvAI 開局（不登入）
	home._set_stack_setup_mode(0)
	home.selected_character_id = MangqiCornerCast.Id.AJI
	home._on_stack_setup_start()
	await process_frame
	await process_frame
	await process_frame
	_assert(home._stack_match_ui != null, "stack match ui")
	_assert(home._stack_match_ui.visible, "stack match visible")
	_assert(home._match_host != null and home._match_host.visible, "match host")

	var ui = home._stack_match_ui
	# 投能對齊 B：阿雞窺車可用
	_assert(ui.has_method("configure_character"), "configure_character")
	_assert(ui.session != null, "session")
	_assert(ui.session.selected_character_id == MangqiCornerCast.Id.AJI, "aji wired")
	_assert(ui._cast_chip != null and str(ui._cast_chip.text).find("阿雞") >= 0, "aji chip")
	_assert(ui._skill_btn != null and ui._skill_btn.visible and not ui._skill_btn.disabled, "aji peek btn")

	# 至少一手：session.try_player_move
	_assert(ui.session.rules != null, "rules")
	var moves: Array = ui.session.rules.get_legal_moves()
	_assert(not moves.is_empty(), "has legal moves")
	var mv = moves[0]
	var ok_move: bool = ui.session.try_player_move(mv)
	_assert(ok_move, "try_player_move first ply")
	_assert(ui.session.rules.plies_played >= 1, "plies>=1")

	# 棋盤若初始化失敗須有繁中提示層（結構存在）；正常路徑 board_init_ok
	if ui._board != null and not ui._board.board_init_ok:
		_assert(ui._board_error_layer != null and ui._board_error_layer.visible, "error layer on fail")
		_assert(str(ui._board_error_label.text).find("立體棋盤載入失敗") >= 0, "zh error text")
		print("SMOKE_WEB_STACK_OPEN_NOTE board_init_failed_with_zh_hint")
	else:
		_assert(ui._board != null and ui._board.board_init_ok, "board init ok headless")

	# 樂天／阿隆哥禁用標明仍可經 configure（勿靜默全關）
	ui.configure_character(MangqiCornerCast.Id.LETIAN)
	ui.start_configured_match(MangqiStackSession.Mode.PVAI)
	await process_frame
	_assert(ui._skill_disabled_label != null and ui._skill_disabled_label.visible, "letian disabled label")
	ui.configure_character(MangqiCornerCast.Id.LONGGE)
	ui.start_configured_match(MangqiStackSession.Mode.PVAI)
	await process_frame
	_assert(ui._skill_disabled_label != null and ui._skill_disabled_label.visible, "longge disabled label")

	print("SMOKE_WEB_STACK_OPEN_OK force_web_guest stack open+one ply+cast adapt")
	quit(0)
