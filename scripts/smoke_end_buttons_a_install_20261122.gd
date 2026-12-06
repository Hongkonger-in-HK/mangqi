## Smoke 2026-11-22: style-A candy rematch/close buttons. Does not change older smokes.
extends SceneTree

const REMATCH := "res://assets/ui/end_overlay/Gemini-endbtn-A-rematch.png"
const CLOSE := "res://assets/ui/end_overlay/Gemini-endbtn-A-close.png"

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_END_BUTTONS_A_INSTALL_20261122_FAIL ", msg)
	quit(1)

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

func _wait(n: int = 4) -> void:
	for _i in n:
		await process_frame

func _style_tex_path(btn: Button) -> String:
	var sb: StyleBox = btn.get_theme_stylebox("normal")
	if sb == null or not (sb is StyleBoxTexture):
		return ""
	var tex: Texture2D = (sb as StyleBoxTexture).texture
	if tex == null:
		return ""
	return str(tex.resource_path)

func _run() -> void:
	print("SMOKE_END_BUTTONS_A_INSTALL_20261122_BEGIN")
	MangqiArtTheme.ensure_ui_font()
	await _test_overlay_buttons()
	await _test_signals()
	await _test_mode_allow_rematch()
	print("SMOKE_END_BUTTONS_A_INSTALL_20261122_OK")
	quit(0)

func _test_overlay_buttons() -> void:
	var ov := MangqiEndOverlay.new()
	root.add_child(ov)
	await _wait(4)
	_assert(ov._rematch_btn != null and ov._close_btn != null, "buttons exist")
	_assert(ov._rematch_btn is Button and ov._close_btn is Button, "still Button (smoke compat)")
	_assert(ov._rematch_btn.text == "新對局", "rematch .text kept for existing smokes")
	_assert(ov._close_btn.text == "關閉", "close .text kept for existing smokes")
	_assert(not ov._rematch_btn.visible, "rematch hidden before show")
	_assert(_style_tex_path(ov._rematch_btn).ends_with("Gemini-endbtn-A-rematch.png"), "rematch uses A candy art")
	_assert(_style_tex_path(ov._close_btn).ends_with("Gemini-endbtn-A-close.png"), "close uses A candy art")
	var want: Vector2 = ov._candy_btn_size()
	_assert(ov._rematch_btn.custom_minimum_size == want, "rematch size " + str(want))
	_assert(ov._close_btn.custom_minimum_size == want, "close size " + str(want))
	_assert(want.y >= 70 and want.y <= 84, "control height near 77 for 68px subject: " + str(want.y))
	_assert(is_equal_approx(want.x / want.y, 1600.0 / 761.0) or abs(want.x / want.y - 1600.0 / 761.0) < 0.02, "keeps source aspect")
	# Labels must not be painted over the art (font fully transparent, 1px).
	_assert(ov._rematch_btn.get_theme_color("font_color").a == 0.0, "rematch font invisible")
	_assert(ov._close_btn.get_theme_color("font_color").a == 0.0, "close font invisible")
	_assert(ov._rematch_btn.get_theme_font_size("font_size") == 1, "rematch font size 1")
	_assert(ov._close_btn.get_theme_font_size("font_size") == 1, "close font size 1")

	ov.show_result(MangqiEndOverlay.Kind.WIN, "你贏了！", "", true)
	await _wait(2)
	_assert(ov._rematch_btn.visible and ov._close_btn.visible, "classic-style rematch+close")
	_assert(ov._graphic.texture != null and str(ov._graphic.texture.resource_path).ends_with("Gemini-winlose-A-victory.png"), "WIN art unchanged")

	ov.show_result(MangqiEndOverlay.Kind.DRAW, "和棋", "", true)
	await _wait(2)
	_assert(ov._title.visible and ov._title.text == "和棋", "DRAW 和棋 still visible")
	_assert(ov._title.get_theme_font_size("font_size") == 32, "DRAW title size unchanged")
	_assert(not ov._graphic.visible and ov._graphic.texture == null, "DRAW no art")
	_assert(ov._rematch_btn.visible, "DRAW honors allow_rematch")

	ov.show_result(MangqiEndOverlay.Kind.WIN, "你贏了", "")
	await _wait(1)
	_assert(not ov._rematch_btn.visible, "default allow_rematch hides rematch")
	_assert(ov._close_btn.visible, "close remains")

	ov.queue_free()
	await _wait(3)
	print("SMOKE overlay buttons OK")

func _test_signals() -> void:
	var ov := MangqiEndOverlay.new()
	root.add_child(ov)
	await _wait(3)
	var rematch_n := [0]
	var close_n := [0]
	ov.rematch_requested.connect(func() -> void: rematch_n[0] += 1)
	ov.closed.connect(func() -> void: close_n[0] += 1)
	ov.show_result(MangqiEndOverlay.Kind.WIN, "你贏了！", "", true)
	await _wait(1)
	ov._rematch_btn.pressed.emit()
	await _wait(1)
	_assert(rematch_n[0] == 1 and close_n[0] == 0, "rematch_requested emitted")
	_assert(not ov.visible, "overlay hides on rematch")
	ov.show_result(MangqiEndOverlay.Kind.LOSS, "你輸了！", "", false)
	await _wait(1)
	ov._close_btn.pressed.emit()
	await _wait(1)
	_assert(close_n[0] == 1 and rematch_n[0] == 1, "closed emitted")
	_assert(not ov.visible, "overlay hides on close")
	ov.queue_free()
	await _wait(2)
	print("SMOKE signals OK")

func _test_mode_allow_rematch() -> void:
	# Classic / four keep rematch; stack / 冚棋 stay close-only via their call sites.
	var classic_s: Script = load("res://scripts/ui/main_ui.gd")
	var classic: Control = classic_s.new()
	root.add_child(classic)
	await _wait(8)
	classic._start_new(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	await _wait(6)
	if classic._ai_timer:
		classic._ai_timer.stop()
	classic.session.rules._forced_outcome = MangqiWinCondition.Outcome.RED_WIN
	classic.session.human_color = MangqiPiece.ColorSide.RED
	classic.session.ai_color = MangqiPiece.ColorSide.BLACK
	classic.session.rules.colors_assigned = true
	classic._show_end_overlay()
	await _wait(2)
	_assert(classic._overlay._rematch_btn.visible and classic._overlay._close_btn.visible, "classic has rematch")
	_assert(_style_tex_path(classic._overlay._rematch_btn).ends_with("Gemini-endbtn-A-rematch.png"), "classic rematch art")
	classic.queue_free()
	await _wait(3)

	var four_s: Script = load("res://scripts/ui/four_main_ui.gd")
	var four: Control = four_s.new()
	root.add_child(four)
	await _wait(8)
	four.start_configured_match(MangqiFourMatchSession.AiLevel.EASY, MangqiFourMatchSession.Mode.PVAI)
	await _wait(8)
	if four.get("_ai_timer") != null and four._ai_timer:
		four._ai_timer.stop()
	four.session.rules._forced_outcome = MangqiWinCondition.Outcome.RED_WIN
	four._on_game_ended()
	await _wait(2)
	_assert(four._overlay._rematch_btn.visible, "four has rematch")
	four.queue_free()
	await _wait(3)

	# stack_main_ui.gd currently fails to parse (session.start arity) on this
	# tree; that predates this button install. Skip instantiation and cover
	# close-only via the 冚棋 call site below.
	var stack_s: Script = load("res://scripts/ui/stack_main_ui.gd")
	if stack_s == null:
		print("SMOKE NOTE stack_main_ui failed to load (pre-existing); 冚棋 covers close-only")
	else:
		print("SMOKE NOTE stack_main_ui loaded object=", stack_s)

	var kam_s: Script = load("res://scripts/ui/kam_main_ui.gd")
	var kam: Control = kam_s.new()
	root.add_child(kam)
	await _wait(8)
	kam.start_configured_match(MangqiKamSession.Mode.PVAI, MangqiKamSession.AiLevel.HARD)
	await _wait(8)
	if kam.get("_ai_timer") != null and kam._ai_timer:
		kam._ai_timer.stop()
	kam.session.rules.outcome = MangqiWinCondition.Outcome.BLACK_WIN
	kam.session.human_color = MangqiKamPiece.ColorSide.RED
	kam._show_end_if_needed()
	await _wait(2)
	_assert(not kam._overlay._rematch_btn.visible, "冚棋 close-only")
	_assert(kam._overlay._close_btn.visible, "冚棋 close visible")
	_assert(kam._overlay._kind == MangqiEndOverlay.Kind.LOSS, "冚棋 loss kind")
	kam.queue_free()
	await _wait(3)
	print("SMOKE mode allow_rematch OK")
