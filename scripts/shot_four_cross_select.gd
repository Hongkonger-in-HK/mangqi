## Windowed proof: right-half turn, shade on the left does not eat the river click.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	get_root().size = Vector2i(1280, 800)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(Vector2i(1280, 800))
	DisplayServer.window_set_position(Vector2i(0, 0))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(home)
	for _i in 8:
		await process_frame
	var ok: bool = home.accounts.login("shotcheck", "shotcheck")
	if not ok:
		ok = home.accounts.register("shotcheck", "shotcheck")
	if not ok:
		print("SHOT_FAIL_LOGIN")
		quit(1)
		return
	home._refresh_auth_ui()
	home._on_start()
	for _j in 4:
		await process_frame
	if not home._mode_select_panel.visible:
		print("SHOT_FAIL_MODE")
		quit(1)
		return
	home._on_choose_four_mode()
	for _k in 2:
		await process_frame
	home._set_four_setup_mode(0)
	home._on_four_setup_start()
	for _n in 12:
		await process_frame
	var ui: Control = home._four_match_ui
	if ui == null or not ui.visible:
		print("SHOT_FAIL_FOUR")
		quit(1)
		return
	ui._ai_timer.stop()
	var rules: MangqiFourMatchRules = ui.session.rules
	var y := 3
	rules.board.clear()
	rules.divider_label = "楚河"
	# Right half: only red (one own hidden). Left: black revealed + own hidden + opp hidden. (3,y) empty.
	rules.board.set_piece(4, y, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(5, y, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(6, y, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(7, y, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	rules.board.set_piece(6, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	rules.board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	rules.board.set_piece(0, 1, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, true))
	rules.board.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, true))
	rules.board.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	rules.board.set_piece(2, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	rules.board.set_piece(3, 2, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	rules.board.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, false))
	rules.board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 8
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_RIGHT
	rules._forced_outcome = MangqiWinCondition.Outcome.NONE
	ui._selected = Vector2i(-1, -1)
	ui._board.set_river_divider(true, "楚河")
	ui._refresh()
	ui._ai_timer.stop()
	for _w in 8:
		await process_frame
	var shade: ColorRect = ui._board._shade_left
	print("SHADE_LEFT vis=", shade.visible, " mouse=", shade.mouse_filter, " ignore=", Control.MOUSE_FILTER_IGNORE)
	if shade == null or not shade.visible or shade.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		print("SHOT_FAIL_SHADE_FILTER")
		quit(1)
		return
	var cross := MangqiMove.new(4, y, 3, y)
	if not rules.is_legal(cross):
		print("SHOT_FAIL_RULE")
		quit(1)
		return
	var pawn_cell: Control = ui._board._cells[4][y]
	var dest_cell: Control = ui._board._cells[3][y]
	await _click_control(pawn_cell)
	print("AFTER_SELECT sel=", ui._selected, " status=", ui._status.text)
	if ui._selected != Vector2i(4, y):
		print("SHOT_FAIL_SELECT")
		quit(1)
		return
	await _click_control(dest_cell)
	ui._ai_timer.stop()
	var landed: MangqiPiece = rules.board.get_piece(3, y)
	print("AFTER_CROSS status=", ui._status.text, " turn=", ui._turn.text, " landed=", landed != null, " from_empty=", rules.board.get_piece(4, y) == null, " phase=", rules.phase)
	if landed == null or landed.type != MangqiPiece.Type.SOLDIER or rules.board.get_piece(4, y) != null:
		print("SHOT_FAIL_CLICK_CROSS")
		quit(1)
		return
	ui._ai_timer.stop()
	if ui._status.text.begins_with("AI"):
		ui._status.text = "移動完成。"
	for _d in 4:
		await process_frame
	var path := abs_out.path_join("four_cross_select_ok.png")
	var img := await _grab()
	if img == null:
		return
	var err := img.save_png(path)
	print("SAVED_CROSS ", path, " err=", err, " img=", img.get_width(), "x", img.get_height(), " when=after_cross")
	print("SHOT_CROSS_OK")
	quit(0)

func _click_control(cell: Control) -> void:
	var disc: Control = cell.get_node_or_null("disc")
	# DiscCell names the button only as a child created in _ready; it is `disc` var, default node name Button.
	var btn: Control = null
	for c in cell.get_children():
		if c is Button:
			btn = c
			break
	var target: Control = btn if btn != null else cell
	var rect: Rect2 = target.get_global_rect()
	var pos: Vector2 = rect.get_center()
	print("CLICK ", target.name, " at ", pos, " size ", rect.size)
	await _click_at(pos)

func _click_at(pos: Vector2) -> void:
	var vp := get_root()
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	vp.push_input(motion, true)
	await process_frame
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = pos
	press.global_position = pos
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	vp.push_input(press, true)
	await process_frame
	await process_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = pos
	release.global_position = pos
	release.button_mask = 0
	vp.push_input(release, true)
	for _i in 4:
		await process_frame

func _grab() -> Image:
	for _i in 3:
		await process_frame
	var tex: ViewportTexture = get_root().get_viewport().get_texture()
	if tex == null:
		print("SHOT_FAIL_TEXTURE")
		quit(1)
		return null
	return tex.get_image()
