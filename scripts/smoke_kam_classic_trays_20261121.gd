## Smoke 2026-11-21: 冚棋去掉戰報，改經典左右吃子托盤；盲吃只顯暗背。
extends SceneTree

const NO_CAST := "本模式不可用技能。"

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_KAM_CLASSIC_TRAYS_20261121_FAIL ", msg)
	quit(1)

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

func _run() -> void:
	print("SMOKE_KAM_CLASSIC_TRAYS_20261121_BEGIN")
	MangqiArtTheme.ensure_ui_font()
	var ui_script: Script = load("res://scripts/ui/kam_main_ui.gd")
	_assert(ui_script != null, "load kam_main_ui")
	var ui: Control = ui_script.new()
	root.add_child(ui)
	await process_frame
	await process_frame
	ui.configure_display_characters(MangqiCornerCast.Id.AJI)
	ui.start_configured_match(MangqiKamSession.Mode.PVAI, MangqiKamSession.AiLevel.HARD)
	await process_frame
	await process_frame
	if ui._ai_timer:
		ui._ai_timer.stop()

	_assert(ui.session != null and ui.session.rules != null, "session")
	_assert(ui.get("_log") == null, "_log must be removed")
	_assert(ui.get("_log_scroll") == null, "_log_scroll must be removed")
	_assert(not _tree_has_text(ui, "戰報"), "戰報 title must not be visible")
	_assert(ui._tray_left != null and ui._tray_right != null, "left/right trays")
	_assert(ui._tray_left is MangqiClassicCapturedTray, "left is classic tray family")
	_assert(ui._tray_right is MangqiClassicCapturedTray, "right is classic tray family")
	_assert(ui._tray_left.data_count() == 0 and ui._tray_right.data_count() == 0, "opening trays empty")
	_assert(ui._no_cast_label != null and ui._no_cast_label.visible, "no-cast visible")
	_assert(str(ui._no_cast_label.text).find(NO_CAST) >= 0, "no-cast text")
	_assert(str(ui.RULES_BODY).find("戰報") < 0, "RULES_BODY must not still say 戰報")
	_assert(str(ui.RULES_BODY).find("暗背") >= 0 or str(ui.RULES_BODY).find("不揭真身") >= 0, "RULES_BODY mentions hidden tray")

	# Revealed capture: red chariot takes a revealed black horse. Left tray shows 馬 face.
	_prepare_file_capture(ui, MangqiKamPiece.Type.HORSE, true)
	var mv := MangqiKamMove.new(0, 7, 0, 3)
	_assert(ui.session.rules.is_legal(mv), "revealed capture must be legal")
	ui._try_move(mv)
	await process_frame
	await process_frame
	_assert(ui._tray_left.data_count() == 1, "left tray has revealed capture")
	_assert(ui._tray_right.data_count() == 0, "right tray still empty")
	var left0: Dictionary = ui._tray_left._data[0]
	_assert(not bool(left0.get("hidden", false)), "revealed capture is not hidden")
	_assert(int(left0["type"]) == int(MangqiKamPiece.Type.HORSE), "revealed type is 馬")
	_assert(int(left0["color"]) == int(MangqiKamPiece.ColorSide.BLACK), "captured black piece")
	var rpath: String = ui._tray_left.slot_art_path(0)
	_assert(rpath.find("lishu/black-ma.png") >= 0, "revealed face path: " + rpath)
	_assert(rpath.find("hidden.png") < 0, "revealed must not use hidden art")

	# Fresh game, then a blind capture of a dark cannon. Tray shows hidden back, no 炮 leak.
	ui.start_configured_match(MangqiKamSession.Mode.PVAI, MangqiKamSession.AiLevel.HARD)
	await process_frame
	if ui._ai_timer:
		ui._ai_timer.stop()
	_prepare_file_capture(ui, MangqiKamPiece.Type.CANNON, false)
	var mv2 := MangqiKamMove.new(0, 7, 0, 3)
	_assert(ui.session.rules.is_legal(mv2), "blind capture must be legal")
	ui._try_move(mv2)
	await process_frame
	await process_frame
	_assert(ui.session.rules.public_captures.size() == 1, "one public capture")
	_assert(bool(ui.session.rules.public_captures[0]["blind"]), "public mark is blind")
	_assert(str(ui.session.rules.public_captures[0]["label"]) == "暗子", "public label is 暗子")
	_assert(ui._tray_left.data_count() == 1, "left tray has blind capture")
	_assert(ui._tray_right.data_count() == 0, "right empty after blind")
	var b0: Dictionary = ui._tray_left._data[0]
	_assert(bool(b0.get("hidden", false)), "blind entry hidden")
	var bpath: String = ui._tray_left.slot_art_path(0)
	_assert(bpath.ends_with("hidden.png"), "blind art is hidden.png: " + bpath)
	# Do not leak 炮 anywhere on screen, including status / warn / hidden labels we still walk.
	var leaked := _tree_has_any_text(ui, ["炮", "砲"])
	_assert(not leaked, "blind capture leaked true name in visible/hidden labels")
	# private log still has the real name internally — UI must not display it
	var priv: Array = ui.session.rules.private_losses_for(MangqiKamPiece.ColorSide.BLACK)
	_assert(priv.size() == 1 and str(priv[0]).find("炮") >= 0, "internal private log still records 炮")
	_assert(not _tree_has_text(ui, "戰報"), "still no 戰報 after captures")
	_assert(ui._no_cast_label.visible, "no-cast still visible")

	print("SMOKE_KAM_CLASSIC_TRAYS_20261121_OK")
	quit(0)

func _prepare_file_capture(ui: Control, victim_type: int, victim_revealed: bool) -> void:
	var rules: MangqiKamRules = ui.session.rules
	rules.board.clear()
	rules.public_captures.clear()
	rules.private_loss_log = {
		MangqiKamPiece.ColorSide.RED: [],
		MangqiKamPiece.ColorSide.BLACK: [],
	}
	rules.last_message = ""
	rules.check_warning = ""
	rules.chase_warning = ""
	rules.no_capture_plies = 0
	rules.plies_played = 0
	rules.outcome = MangqiWinCondition.Outcome.NONE
	rules.side_to_move = MangqiKamPiece.ColorSide.RED
	var rk := MangqiKamPiece.new(MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true)
	var bk := MangqiKamPiece.new(MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true)
	rules.board.set_piece(4, 9, rk)
	rules.board.set_piece(4, 0, bk)
	# Block flying generals.
	var mid := MangqiKamPiece.new(MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.RED, true)
	rules.board.set_piece(4, 5, mid)
	var ju := MangqiKamPiece.new(MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true)
	rules.board.set_piece(0, 7, ju)
	var vic := MangqiKamPiece.new(victim_type, MangqiKamPiece.ColorSide.BLACK, victim_revealed)
	vic.start_x = 0
	vic.start_y = 3
	rules.board.set_piece(0, 3, vic)
	ui._board.set_board(rules.board)
	ui._clear_selection()
	ui._refresh_hud()

func _tree_has_text(node: Node, needle: String) -> bool:
	if node is Label and (node as Label).visible and str((node as Label).text).find(needle) >= 0:
		return true
	if node is Button and (node as Button).visible and str((node as Button).text).find(needle) >= 0:
		return true
	for c in node.get_children():
		if _tree_has_text(c, needle):
			return true
	return false

func _tree_has_any_text(node: Node, needles: Array) -> bool:
	# Include hidden labels too: a leak in a hidden status node is still a leak for this check.
	if node is Label:
		var t := str((node as Label).text)
		for n in needles:
			if t.find(str(n)) >= 0:
				return true
	if node is Button:
		var t2 := str((node as Button).text)
		for n2 in needles:
			if t2.find(str(n2)) >= 0:
				return true
	for c in node.get_children():
		if _tree_has_any_text(c, needles):
			return true
	return false
