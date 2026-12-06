## Screenshot + smoke: choice popup appears; 取消 clears piece+target selection.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SHOT_STACK_CANCEL_CLEAR_BEGIN")
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 10:
		await process_frame

	var ok: bool = home.accounts.login("stackcancel", "stackcancel")
	if not ok:
		ok = home.accounts.register("stackcancel", "stackcancel")
		if ok:
			home.accounts.login("stackcancel", "stackcancel")
	if not home.accounts.is_logged_in():
		home.accounts.register("stackcancel2", "stackcancel2")
		home.accounts.login("stackcancel2", "stackcancel2")
	if not home.accounts.is_logged_in():
		print("SHOT_STACK_CANCEL_CLEAR_FAIL_LOGIN")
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
		print("SHOT_STACK_CANCEL_CLEAR_FAIL_MATCH")
		quit(1)
		return

	var match_ui = home._stack_match_ui
	var board = match_ui._board
	board.reset_camera()
	for _i in 8:
		await process_frame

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

	# Select piece then target → popup must appear; board must NOT change yet.
	var count_before: int = rules.board.count_all_on_board()
	var top_before: MangqiPiece = rules.board.top_at(1, 1)
	match_ui._on_cell(1, 1)
	for _i in 4:
		await process_frame
	match_ui._on_cell(2, 1)
	for _i in 10:
		await process_frame

	if not match_ui._choice_panel.visible:
		print("SHOT_STACK_CANCEL_CLEAR_FAIL_NO_POPUP")
		quit(1)
		return
	if rules.board.count_all_on_board() != count_before:
		print("SHOT_STACK_CANCEL_CLEAR_FAIL_AUTO_COMMIT_COUNT")
		quit(1)
		return
	if rules.board.top_at(1, 1) != top_before:
		print("SHOT_STACK_CANCEL_CLEAR_FAIL_AUTO_COMMIT_TOP")
		quit(1)
		return
	if match_ui._selected != Vector2i(1, 1):
		print("SHOT_STACK_CANCEL_CLEAR_FAIL_SELECT ", match_ui._selected)
		quit(1)
		return

	var out_popup := abs_out.path_join("stack_cancel_popup.png")
	_save_shot(out_popup)
	print("SHOT_STACK_CANCEL_POPUP ", out_popup)

	# Cancel → fully clear selection + highlights
	match_ui._on_choice_cancel()
	for _i in 8:
		await process_frame

	if match_ui._choice_panel.visible:
		print("SHOT_STACK_CANCEL_CLEAR_FAIL_POPUP_STILL")
		quit(1)
		return
	if match_ui._selected != Vector2i(-1, -1):
		print("SHOT_STACK_CANCEL_CLEAR_FAIL_SELECTED ", match_ui._selected)
		quit(1)
		return
	if board.selected != Vector2i(-1, -1):
		print("SHOT_STACK_CANCEL_CLEAR_FAIL_BOARD_SELECTED ", board.selected)
		quit(1)
		return
	if board.highlights.size() > 0:
		print("SHOT_STACK_CANCEL_CLEAR_FAIL_HIGHLIGHTS ", board.highlights)
		quit(1)
		return
	if rules.board.top_at(1, 1) != top_before:
		print("SHOT_STACK_CANCEL_CLEAR_FAIL_BOARD_CHANGED")
		quit(1)
		return

	var out_cleared := abs_out.path_join("stack_cancel_cleared.png")
	_save_shot(out_cleared)
	print("SHOT_STACK_CANCEL_CLEARED ", out_cleared)

	# Double-click same legal target again still must not commit without popup button
	match_ui._on_cell(1, 1)
	for _i in 3:
		await process_frame
	match_ui._on_cell(2, 1)
	for _i in 3:
		await process_frame
	match_ui._on_cell(2, 1)  # re-click target
	for _i in 6:
		await process_frame
	if rules.board.top_at(1, 1) != top_before:
		print("SHOT_STACK_CANCEL_CLEAR_FAIL_DOUBLE_COMMIT")
		quit(1)
		return
	if not match_ui._choice_panel.visible:
		print("SHOT_STACK_CANCEL_CLEAR_FAIL_REPOPUP")
		quit(1)
		return

	print("SHOT_STACK_CANCEL_CLEAR_OK")
	quit(0)

func _save_shot(path: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
