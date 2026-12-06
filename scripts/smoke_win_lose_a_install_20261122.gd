## Smoke 2026-11-22: style-A win/lose overlay + Kind.DRAW call sites.
extends SceneTree

const VICTORY := "res://assets/ui/end_overlay/Gemini-winlose-A-victory.png"
const DEFEAT := "res://assets/ui/end_overlay/Gemini-winlose-A-defeat.png"

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_WIN_LOSE_A_INSTALL_20261122_FAIL ", msg)
	quit(1)

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

func _wait(n: int = 4) -> void:
	for _i in n:
		await process_frame

func _tex_path(tex: Texture2D) -> String:
	if tex == null:
		return ""
	return str(tex.resource_path)

func _is_old_trophy(tex: Texture2D) -> bool:
	if tex == null:
		return false
	# Old procedural festive/sad images are 320×200.
	return tex.get_width() == 320 and tex.get_height() == 200

func _run() -> void:
	print("SMOKE_WIN_LOSE_A_INSTALL_20261122_BEGIN")
	MangqiArtTheme.ensure_ui_font()
	await _test_overlay_direct()
	await _test_classic_call_sites()
	await _test_four_call_sites()
	await _test_stack_call_sites()
	await _test_kam_call_sites()
	print("SMOKE_WIN_LOSE_A_INSTALL_20261122_OK")
	quit(0)

func _test_overlay_direct() -> void:
	var ov := MangqiEndOverlay.new()
	root.add_child(ov)
	await _wait(4)
	_assert(ov._rematch_btn != null and not ov._rematch_btn.visible, "rematch hidden before show")
	_assert(ov._close_btn != null and ov._close_btn.text == "關閉", "close label")

	# WIN + redundant banner + rematch
	ov.show_result(MangqiEndOverlay.Kind.WIN, "你贏了！", "", true)
	await _wait(2)
	_assert(ov.visible, "WIN overlay visible")
	_assert(ov._kind == MangqiEndOverlay.Kind.WIN, "kind WIN")
	_assert(ov._graphic.visible, "WIN graphic visible")
	_assert(ov._graphic.texture != null, "WIN has texture")
	_assert(not _is_old_trophy(ov._graphic.texture), "WIN is not old 320x200 trophy")
	_assert(_tex_path(ov._graphic.texture).ends_with("Gemini-winlose-A-victory.png"), "WIN loads A victory: " + _tex_path(ov._graphic.texture))
	_assert(ov._graphic.texture.get_width() == 2752 and ov._graphic.texture.get_height() == 1536, "WIN art size 2752x1536")
	_assert(ov._graphic.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "stretch KEEP_ASPECT_CENTERED")
	_assert(is_equal_approx(ov._graphic.anchor_right, 1.0) and is_equal_approx(ov._graphic.anchor_bottom, 1.0), "graphic full-rect")
	_assert(ov._graphic.custom_minimum_size != Vector2(280, 180), "no longer 280x180 box")
	_assert(not ov._title.visible, "redundant 你贏了！ hidden")
	_assert(ov._title.text == "你贏了！", "title text retained")
	_assert(ov._rematch_btn.visible, "allow_rematch true shows 新對局")
	_assert(ov._close_btn.visible, "close visible on WIN")
	_assert(not ov._sub.visible, "empty subtitle hidden")

	ov.show_result(MangqiEndOverlay.Kind.WIN, "你贏了", "")
	await _wait(1)
	_assert(not ov._title.visible, "redundant 你贏了 hidden")
	_assert(not ov._rematch_btn.visible, "default allow_rematch hides 新對局")

	# LOSS
	ov.show_result(MangqiEndOverlay.Kind.LOSS, "你輸了！", "副標測試", true)
	await _wait(2)
	_assert(ov._kind == MangqiEndOverlay.Kind.LOSS, "kind LOSS")
	_assert(ov._graphic.visible and ov._graphic.texture != null, "LOSS graphic visible")
	_assert(not _is_old_trophy(ov._graphic.texture), "LOSS is not old sad 320x200")
	_assert(_tex_path(ov._graphic.texture).ends_with("Gemini-winlose-A-defeat.png"), "LOSS loads A defeat")
	_assert(ov._graphic.texture.get_width() == 2752, "LOSS art width")
	_assert(not ov._title.visible, "redundant 你輸了！ hidden")
	_assert(ov._sub.visible and ov._sub.text == "副標測試", "subtitle still shown")
	_assert(ov._rematch_btn.visible and ov._close_btn.visible, "LOSS rematch+close")

	ov.show_result(MangqiEndOverlay.Kind.LOSS, "你輸了")
	await _wait(1)
	_assert(not ov._title.visible, "redundant 你輸了 hidden")

	# Info titles stay visible (smaller, not banners)
	ov.show_result(MangqiEndOverlay.Kind.PVP_WIN, "（ShotPlayer）贏了！", "", true)
	await _wait(1)
	_assert(ov._title.visible, "info title （名字）贏了！ shown")
	_assert(ov._title.text == "（ShotPlayer）贏了！", "pvp winner text")
	_assert(ov._title.get_theme_font_size("font_size") <= 36, "info title <= 36px")
	_assert(ov._title.get_theme_font_size("font_size") >= 28, "info title >= 28px")
	_assert(_tex_path(ov._graphic.texture).ends_with("Gemini-winlose-A-victory.png"), "PVP_WIN uses A victory")
	_assert(ov._rematch_btn.visible, "PVP rematch when allowed")

	for pair in [["紅方勝", MangqiEndOverlay.Kind.PVP_WIN], ["黑方勝", MangqiEndOverlay.Kind.PVP_WIN], ["長捉落敗", MangqiEndOverlay.Kind.LOSS], ["棋王點頭", MangqiEndOverlay.Kind.WIN], ["棋王收下了", MangqiEndOverlay.Kind.LOSS]]:
		ov.show_result(pair[1], pair[0], "")
		await _wait(1)
		_assert(ov._title.visible, "info title shown: " + str(pair[0]))
		_assert(ov._title.text == str(pair[0]), "info title text: " + str(pair[0]))
		_assert(not ov._rematch_btn.visible, "default rematch hidden for " + str(pair[0]))

	# DRAW: no A art, no old trophy, title visible, rematch flag honored
	ov.show_result(MangqiEndOverlay.Kind.DRAW, "和棋", "", true)
	await _wait(2)
	_assert(ov._kind == MangqiEndOverlay.Kind.DRAW, "kind DRAW")
	_assert(ov._graphic.texture == null, "DRAW has no texture")
	_assert(not ov._graphic.visible, "DRAW graphic hidden")
	_assert(ov._title.visible and ov._title.text == "和棋", "DRAW title visible")
	_assert(ov._rematch_btn.visible and ov._close_btn.visible, "DRAW rematch+close when allowed")

	ov.show_result(MangqiEndOverlay.Kind.DRAW, "強制和棋")
	await _wait(1)
	_assert(ov._title.visible and ov._title.text == "強制和棋", "強制和棋 title")
	_assert(not ov._graphic.visible and ov._graphic.texture == null, "強制和棋 no art")
	_assert(not ov._rematch_btn.visible, "DRAW default no rematch")

	ov.show_result(MangqiEndOverlay.Kind.DRAW, "和局", "")
	await _wait(1)
	_assert(ov._title.visible and ov._title.text == "和局", "和局 title")
	_assert(not ov._graphic.visible, "和局 no art")

	ov.queue_free()
	await _wait(3)
	print("SMOKE overlay-direct OK")

func _test_classic_call_sites() -> void:
	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	_assert(ui_script != null, "load main_ui")
	var ui: Control = ui_script.new()
	root.add_child(ui)
	await _wait(8)
	ui._start_new(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	await _wait(6)
	if ui._ai_timer:
		ui._ai_timer.stop()
	_assert(ui.session != null and ui._overlay != null, "classic session+overlay")

	ui.session.rules._forced_outcome = MangqiWinCondition.Outcome.DRAW
	ui._show_end_overlay()
	await _wait(2)
	_assert(ui._overlay._kind == MangqiEndOverlay.Kind.DRAW, "classic PVAI draw uses DRAW")
	_assert(not ui._overlay._graphic.visible and ui._overlay._graphic.texture == null, "classic PVAI draw has no A/trophy art")
	_assert(ui._overlay._rematch_btn.visible, "classic allow_rematch stays true")
	_assert(ui._overlay._title.visible, "classic draw title visible")

	ui.session.rules._forced_outcome = MangqiWinCondition.Outcome.RED_WIN
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.colors_assigned = true
	ui._show_end_overlay()
	await _wait(2)
	_assert(ui._overlay._kind == MangqiEndOverlay.Kind.WIN, "classic PVAI human win")
	_assert(_tex_path(ui._overlay._graphic.texture).ends_with("Gemini-winlose-A-victory.png"), "classic win uses A victory")

	ui.session.human_color = MangqiPiece.ColorSide.BLACK
	ui._show_end_overlay()
	await _wait(2)
	_assert(ui._overlay._kind == MangqiEndOverlay.Kind.LOSS, "classic PVAI human loss")
	_assert(_tex_path(ui._overlay._graphic.texture).ends_with("Gemini-winlose-A-defeat.png"), "classic loss uses A defeat")

	ui.player_b_username = "RivalPlayer"
	ui._start_new(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVP)
	await _wait(6)
	if ui._ai_timer:
		ui._ai_timer.stop()
	_assert(ui.session != null and ui.session.mode == MangqiMatchSession.Mode.PVP, "classic PVP session started")
	ui.session.rules._forced_outcome = MangqiWinCondition.Outcome.DRAW
	ui._show_end_overlay()
	await _wait(2)
	_assert(ui._overlay._kind == MangqiEndOverlay.Kind.DRAW, "classic PVP draw uses DRAW")
	_assert(not ui._overlay._graphic.visible, "classic PVP draw no art")
	_assert(ui._overlay._rematch_btn.visible, "classic PVP rematch stays true")

	ui.session.rules._forced_outcome = MangqiWinCondition.Outcome.BLACK_WIN
	ui.session.rules.colors_assigned = true
	ui._show_end_overlay()
	await _wait(2)
	_assert(ui._overlay._kind == MangqiEndOverlay.Kind.PVP_WIN, "classic PVP decisive uses PVP_WIN")
	_assert(_tex_path(ui._overlay._graphic.texture).ends_with("Gemini-winlose-A-victory.png"), "classic PVP win art")

	ui.queue_free()
	await _wait(3)
	print("SMOKE classic call sites OK")

func _test_four_call_sites() -> void:
	var ui_script: Script = load("res://scripts/ui/four_main_ui.gd")
	_assert(ui_script != null, "load four_main_ui")
	var ui: Control = ui_script.new()
	root.add_child(ui)
	await _wait(8)
	ui.start_configured_match(MangqiFourMatchSession.AiLevel.EASY, MangqiFourMatchSession.Mode.PVAI)
	await _wait(8)
	if ui._ai_timer:
		ui._ai_timer.stop()
	_assert(ui.session != null and ui._overlay != null, "four session+overlay")

	ui.session.rules._forced_outcome = MangqiWinCondition.Outcome.DRAW
	ui._on_game_ended()
	await _wait(2)
	_assert(ui._overlay._kind == MangqiEndOverlay.Kind.DRAW, "four PVAI draw uses DRAW")
	_assert(not ui._overlay._graphic.visible and ui._overlay._graphic.texture == null, "four PVAI draw no art")
	_assert(ui._overlay._rematch_btn.visible, "four allow_rematch stays true")

	ui.player_b_username = "RivalPlayer"
	ui.start_configured_match(MangqiFourMatchSession.AiLevel.EASY, MangqiFourMatchSession.Mode.PVP, "RivalPlayer")
	await _wait(8)
	if ui._ai_timer:
		ui._ai_timer.stop()
	_assert(ui.session != null and ui.session.mode == MangqiFourMatchSession.Mode.PVP, "four PVP session started")
	ui.session.rules._forced_outcome = MangqiWinCondition.Outcome.DRAW
	ui._on_game_ended()
	await _wait(2)
	_assert(ui._overlay._kind == MangqiEndOverlay.Kind.DRAW, "four PVP draw uses DRAW")
	_assert(not ui._overlay._graphic.visible, "four PVP draw no art")

	ui.session.rules._forced_outcome = MangqiWinCondition.Outcome.RED_WIN
	ui._on_game_ended()
	await _wait(2)
	_assert(ui._overlay._kind == MangqiEndOverlay.Kind.PVP_WIN, "four PVP decisive uses PVP_WIN")

	ui.queue_free()
	await _wait(3)
	print("SMOKE four call sites OK")

func _test_stack_call_sites() -> void:
	var ui_script: Script = load("res://scripts/ui/stack_main_ui.gd")
	_assert(ui_script != null, "load stack_main_ui")
	var ui: Control = ui_script.new()
	root.add_child(ui)
	await _wait(8)
	ui.start_configured_match(MangqiStackSession.Mode.PVAI)
	await _wait(8)
	if ui.get("_ai_timer") != null and ui._ai_timer:
		ui._ai_timer.stop()
	_assert(ui.session != null and ui._overlay != null, "stack session+overlay")

	ui.session.rules.outcome = MangqiWinCondition.Outcome.DRAW
	ui._show_end_if_needed()
	await _wait(2)
	_assert(ui._overlay._kind == MangqiEndOverlay.Kind.DRAW, "stack DRAW kind")
	_assert(ui._overlay._title.text == "和棋", "stack draw title 和棋")
	_assert(not ui._overlay._graphic.visible and ui._overlay._graphic.texture == null, "stack draw no art")
	_assert(not ui._overlay._rematch_btn.visible, "stack rematch stays off")

	ui.session.rules.outcome = MangqiWinCondition.Outcome.RED_WIN
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui._show_end_if_needed()
	await _wait(2)
	_assert(ui._overlay._kind == MangqiEndOverlay.Kind.WIN, "stack PVAI win")
	_assert(_tex_path(ui._overlay._graphic.texture).ends_with("Gemini-winlose-A-victory.png"), "stack win A art")
	_assert(not ui._overlay._title.visible, "stack 你贏了 hidden")

	ui.queue_free()
	await _wait(3)
	print("SMOKE stack call sites OK")

func _test_kam_call_sites() -> void:
	var ui_script: Script = load("res://scripts/ui/kam_main_ui.gd")
	_assert(ui_script != null, "load kam_main_ui")
	var ui: Control = ui_script.new()
	root.add_child(ui)
	await _wait(8)
	ui.start_configured_match(MangqiKamSession.Mode.PVAI, MangqiKamSession.AiLevel.HARD)
	await _wait(8)
	if ui.get("_ai_timer") != null and ui._ai_timer:
		ui._ai_timer.stop()
	_assert(ui.session != null and ui._overlay != null, "kam session+overlay")

	ui.session.rules.outcome = MangqiWinCondition.Outcome.DRAW
	ui._show_end_if_needed()
	await _wait(2)
	_assert(ui._overlay._kind == MangqiEndOverlay.Kind.DRAW, "kam DRAW kind")
	_assert(ui._overlay._title.text == "和棋", "kam draw title 和棋")
	_assert(not ui._overlay._graphic.visible and ui._overlay._graphic.texture == null, "kam draw no art")
	_assert(not ui._overlay._rematch_btn.visible, "kam rematch stays off")

	ui.session.rules.outcome = MangqiWinCondition.Outcome.BLACK_WIN
	ui.session.human_color = MangqiKamPiece.ColorSide.RED
	ui._show_end_if_needed()
	await _wait(2)
	_assert(ui._overlay._kind == MangqiEndOverlay.Kind.LOSS, "kam PVAI loss")
	_assert(_tex_path(ui._overlay._graphic.texture).ends_with("Gemini-winlose-A-defeat.png"), "kam loss A art")
	_assert(not ui._overlay._title.visible, "kam 你輸了 hidden")

	ui.queue_free()
	await _wait(3)
	print("SMOKE kam call sites OK")
