## Screenshot stack rules v3: opening + 移動/吃 dual choice UI.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SHOT_STACK_RULES_V3_BEGIN")
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 10:
		await process_frame

	var ok: bool = home.accounts.login("stackrule2", "stackrule2")
	if not ok:
		ok = home.accounts.register("stackrule2", "stackrule2")
		if ok:
			home.accounts.login("stackrule2", "stackrule2")
	if not home.accounts.is_logged_in():
		home.accounts.register("stackrule2b", "stackrule2b")
		home.accounts.login("stackrule2b", "stackrule2b")
	if not home.accounts.is_logged_in():
		print("SHOT_STACK_RULES_V3_FAIL_LOGIN")
		quit(1)
		return

	home._refresh_auth_ui()
	home._on_start()
	for _i in 12:
		await process_frame
	home._on_choose_stack_mode()
	for _i in 8:
		await process_frame
	home._on_stack_setup_start()
	for _i in 30:
		await process_frame

	if home._stack_match_ui == null or not home._stack_match_ui.visible:
		print("SHOT_STACK_RULES_V3_FAIL_MATCH")
		quit(1)
		return

	var match_ui = home._stack_match_ui
	var board = match_ui._board
	board.reset_camera()
	for _i in 8:
		await process_frame

	var out0 := abs_out.path_join("stack_rules_v2_opening.png")
	_save_shot(out0)
	print("SHOT_STACK_RULES_V3_OPENING ", out0)

	# Build dual-choice position: clear board, place same-height enemy adjacent, select red.
	var rules = match_ui.session.rules
	rules.board.clear()
	MangqiPiece.reset_id_counter()
	var red := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var blk := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true)
	# Fill other cells lightly so board still looks like a match
	for x in 4:
		for y in 4:
			if x == 1 and y == 1:
				continue
			if x == 2 and y == 1:
				continue
			rules.board.push_top(x, y, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED if ((x + y) % 2 == 0) else MangqiPiece.ColorSide.BLACK, false))
	rules.board.push_top(1, 1, red)
	rules.board.push_top(2, 1, blk)
	rules.color_assigned = true
	rules.side_to_move = MangqiPiece.ColorSide.RED
	rules.plies_played = 4
	match_ui.session.human_color = MangqiPiece.ColorSide.RED
	match_ui._board.set_board(rules.board)
	match_ui._clear_selection()
	match_ui._refresh_hud()
	for _i in 6:
		await process_frame

	# Select red then click black → dual choice buttons
	match_ui._on_cell(1, 1)
	for _i in 4:
		await process_frame
	match_ui._on_cell(2, 1)
	for _i in 8:
		await process_frame

	var out1 := abs_out.path_join("stack_rules_v3_move_eat.png")
	_save_shot(out1)
	print("SHOT_STACK_RULES_V3_DUAL ", out1)
	print("SHOT_STACK_RULES_V3_CHOICE_VISIBLE capture=", match_ui._capture_choice_btn.visible, " step=", match_ui._step_choice_btn.visible)
	print("SHOT_STACK_RULES_V3_OK")
	quit(0)

func _save_shot(path: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
