## Screenshot: cream rounded action popup 移動／吃 （子）／取消 (stack only).
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SHOT_STACK_ACTION_POPUP_BEGIN")
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 10:
		await process_frame

	var ok: bool = home.accounts.login("stackpopup", "stackpopup")
	if not ok:
		ok = home.accounts.register("stackpopup", "stackpopup")
		if ok:
			home.accounts.login("stackpopup", "stackpopup")
	if not home.accounts.is_logged_in():
		home.accounts.register("stackpopup2", "stackpopup2")
		home.accounts.login("stackpopup2", "stackpopup2")
	if not home.accounts.is_logged_in():
		print("SHOT_STACK_ACTION_POPUP_FAIL_LOGIN")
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
		print("SHOT_STACK_ACTION_POPUP_FAIL_MATCH")
		quit(1)
		return

	var match_ui = home._stack_match_ui
	var board = match_ui._board
	board.reset_camera()
	for _i in 8:
		await process_frame

	# Dual choice: same-layer red chariot vs black horse → 移動 + 吃 + 取消
	var rules = match_ui.session.rules
	rules.board.clear()
	MangqiPiece.reset_id_counter()
	var red := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var blk := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true)
	for x in 4:
		for y in 4:
			if (x == 1 and y == 1) or (x == 2 and y == 1):
				continue
			rules.board.push_top(x, y, MangqiPiece.new(
				MangqiPiece.Type.SOLDIER,
				MangqiPiece.ColorSide.RED if ((x + y) % 2 == 0) else MangqiPiece.ColorSide.BLACK,
				false
			))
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

	match_ui._on_cell(1, 1)
	for _i in 4:
		await process_frame
	match_ui._on_cell(2, 1)
	for _i in 10:
		await process_frame

	var out1 := abs_out.path_join("stack_action_popup_three.png")
	_save_shot(out1)
	print("SHOT_STACK_ACTION_POPUP_THREE ", out1)
	print(
		"SHOT_STACK_ACTION_POPUP_VIS panel=", match_ui._choice_panel.visible,
		" move=", match_ui._choice_move_btn.visible,
		" eat=", match_ui._choice_eat_btn.visible,
		" cancel=", match_ui._choice_cancel_btn.visible,
		" flip=", match_ui._choice_flip_btn.visible if match_ui._choice_flip_btn != null else false,
		" eat_text=", match_ui._choice_eat_btn.text,
		" btn_h=", match_ui._choice_move_btn.custom_minimum_size.y
	)

	# Flip-only: select dark top → 翻棋／取消 in compact popup
	match_ui._hide_choice_popup()
	rules.board.clear()
	MangqiPiece.reset_id_counter()
	for x in 4:
		for y in 4:
			rules.board.push_top(x, y, MangqiPiece.new(
				MangqiPiece.Type.SOLDIER,
				MangqiPiece.ColorSide.RED if ((x + y) % 2 == 0) else MangqiPiece.ColorSide.BLACK,
				false
			))
			rules.board.push_top(x, y, MangqiPiece.new(
				MangqiPiece.Type.HORSE,
				MangqiPiece.ColorSide.BLACK if ((x + y) % 2 == 0) else MangqiPiece.ColorSide.RED,
				false
			))
	rules.color_assigned = true
	rules.side_to_move = MangqiPiece.ColorSide.RED
	rules.plies_played = 4
	match_ui.session.human_color = MangqiPiece.ColorSide.RED
	match_ui._board.set_board(rules.board)
	match_ui._clear_selection()
	match_ui._refresh_hud()
	for _i in 6:
		await process_frame
	match_ui._on_cell(1, 1)  # dark top → flip popup
	for _i in 10:
		await process_frame
	var out_flip := abs_out.path_join("stack_action_popup_flip.png")
	_save_shot(out_flip)
	print("SHOT_STACK_ACTION_POPUP_FLIP ", out_flip)
	print(
		"SHOT_STACK_ACTION_POPUP_FLIP_VIS panel=", match_ui._choice_panel.visible,
		" flip=", match_ui._choice_flip_btn.visible if match_ui._choice_flip_btn != null else false,
		" flip_text=", match_ui._choice_flip_btn.text if match_ui._choice_flip_btn != null else "?",
		" move=", match_ui._choice_move_btn.visible,
		" btn_size=", match_ui._choice_flip_btn.custom_minimum_size if match_ui._choice_flip_btn != null else Vector2.ZERO
	)

	# Vertical eat: stack 車 under 帥 same cell → 吃 （車）
	match_ui._hide_choice_popup()
	rules.board.clear()
	MangqiPiece.reset_id_counter()
	var under := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true)
	var top := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true)
	# Horse cannot capture chariot by rank — use general/帥 over chariot? 
	# VCAPTURE uses can_capture(top, below). 帥/將 captures 車.
	top = MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true)
	for x in 4:
		for y in 4:
			if x == 1 and y == 1:
				continue
			rules.board.push_top(x, y, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false))
	rules.board.push_top(1, 1, under)
	rules.board.push_top(1, 1, top)
	rules.color_assigned = true
	rules.side_to_move = MangqiPiece.ColorSide.RED
	match_ui.session.human_color = MangqiPiece.ColorSide.RED
	match_ui._board.set_board(rules.board)
	match_ui._clear_selection()
	match_ui._refresh_hud()
	for _i in 6:
		await process_frame
	match_ui._on_cell(1, 1)
	for _i in 4:
		await process_frame
	match_ui._on_cell(1, 1)  # same cell → vcapture popup
	for _i in 10:
		await process_frame

	var out2 := abs_out.path_join("stack_action_popup_vcapture.png")
	_save_shot(out2)
	print("SHOT_STACK_ACTION_POPUP_VCAP ", out2)
	print(
		"SHOT_STACK_ACTION_POPUP_VCAP_VIS panel=", match_ui._choice_panel.visible,
		" eat_text=", match_ui._choice_eat_btn.text if match_ui._choice_eat_btn != null else "?"
	)
	print("SHOT_STACK_ACTION_POPUP_OK")
	quit(0)

func _save_shot(path: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
