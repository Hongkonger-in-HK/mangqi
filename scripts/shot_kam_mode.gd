## Visual shots for 冚棋: mode select, opening board, after reveal, end.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var out_dir := "res://Docs/screenshots"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))

	# 1) Mode select via home UI
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root_win := get_root()
	root_win.add_child(home)
	await get_root().get_tree().process_frame
	await get_root().get_tree().process_frame

	# Login as guest-ish: register/login test user if needed
	var acc: MangqiAccountService = home.accounts
	if not acc.user_exists("kamshot"):
		acc.register("kamshot", "kamshot1")
	else:
		acc.login("kamshot", "kamshot1")
	home._refresh_auth_ui()
	# Open mode select
	if home.has_method("_show_home"):
		home._show_home()
	# Simulate start → mode select
	home._home_root.visible = true
	home._mode_select_panel.visible = true
	home._mode_select_panel.move_to_front()
	await get_root().get_tree().process_frame
	await get_root().get_tree().create_timer(0.3).timeout
	_shot("kam_mode_select.png")

	# 2) Open kam setup
	home._on_choose_kam_mode()
	await get_root().get_tree().process_frame
	await get_root().get_tree().create_timer(0.2).timeout
	_shot("kam_setup.png")

	# 3) Start PvAI match → opening board
	home._open_kam_match(MangqiKamSession.Mode.PVAI, MangqiKamSession.AiLevel.EASY, "")
	await get_root().get_tree().process_frame
	await get_root().get_tree().create_timer(0.5).timeout
	_shot("kam_opening.png")

	# 4) Reveal a move
	var kui = home._kam_match_ui
	if kui != null and kui.session != null:
		var moves: Array = kui.session.rules.get_legal_moves()
		var quiet = null
		for m in moves:
			var mv: MangqiKamMove = m
			var piece: MangqiKamPiece = kui.session.rules.board.get_piece(mv.from_x, mv.from_y)
			if piece != null and not piece.is_revealed and kui.session.rules.board.get_piece(mv.to_x, mv.to_y) == null:
				quiet = mv
				break
		if quiet == null and moves.size() > 0:
			quiet = moves[0]
		if quiet != null:
			kui.session.try_player_move(quiet)
			kui._board.set_board(kui.session.rules.board)
			kui._refresh_hud()
	await get_root().get_tree().process_frame
	await get_root().get_tree().create_timer(0.4).timeout
	_shot("kam_after_reveal.png")

	# 5) Resign → end overlay
	if kui != null and kui.session != null and not kui.session.is_finished():
		kui.session.resign_human()
		kui._refresh_hud()
		kui._show_end_if_needed()
	await get_root().get_tree().process_frame
	await get_root().get_tree().create_timer(0.4).timeout
	_shot("kam_end.png")

	print("SHOT_KAM_DONE")
	quit(0)

func _shot(name: String) -> void:
	var img: Image = get_root().get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://Docs/screenshots/%s" % name)
	img.save_png(path)
	print("SHOT_KAM_SAVED ", path)
