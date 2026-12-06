## Screenshot textured 3D stack with several revealed faces (漢字明面 visible).
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SHOT_STACK_TEX_BEGIN")
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 10:
		await process_frame

	var ok: bool = home.accounts.login("stacktex", "stacktex")
	if not ok:
		ok = home.accounts.register("stacktex", "stacktex")
		if ok:
			home.accounts.login("stacktex", "stacktex")
	if not home.accounts.is_logged_in():
		print("SHOT_STACK_TEX_FAIL_LOGIN")
		quit(1)
		return

	home._refresh_auth_ui()
	home._on_start()
	for _i in 12:
		await process_frame
	home._on_choose_stack_mode()
	for _i in 8:
		await process_frame
	# Prefer hotseat so we can flip many without AI
	home._set_stack_setup_mode(1)  # hotseat
	home._on_stack_setup_start()
	for _i in 30:
		await process_frame

	if home._stack_match_ui == null or not home._stack_match_ui.visible:
		print("SHOT_STACK_TEX_FAIL_MATCH")
		quit(1)
		return

	var ui = home._stack_match_ui
	var view = ui._board
	var session = ui.session
	if view == null or session == null:
		print("SHOT_STACK_TEX_FAIL_OBJS")
		quit(1)
		return

	# Flip several top dark pieces via legal moves (and force-reveal extras for diversity).
	var flipped := 0
	var want := [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0),
		Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
	]
	for cell in want:
		var mv := MangqiStackMove.new(MangqiStackMove.Kind.FLIP, cell.x, cell.y, cell.x, cell.y)
		if session.rules.is_legal(mv):
			if session.mode == MangqiStackSession.Mode.HOTSEAT:
				session.rules.try_apply(mv)
			else:
				session.try_player_move(mv)
			flipped += 1
		# After first flip in PVAI, AI may need a turn — skip further try_player if blocked
		if session.mode == MangqiStackSession.Mode.PVAI and not session.is_human_turn():
			session.do_ai_move()

	# Force-reveal remaining tops in front rows so many face albedos show (visual QA only).
	var board: MangqiStackBoard = session.rules.board
	for x in 4:
		for y in 2:
			var top: MangqiPiece = board.top_at(x, y)
			if top != null and not top.is_revealed:
				top.is_revealed = true
				flipped += 1

	ui._refresh_hud()
	# Tilt camera more top-down so face glyphs read clearly
	view.reset_camera()
	view._orbit_pitch = 1.15
	view._orbit_yaw = 0.35
	view._orbit_dist = 6.4
	view._update_camera()
	for _i in 16:
		await process_frame

	var path := abs_out.path_join("stack_3d_textured.png")
	_save_shot(path)
	print("SHOT_STACK_TEX_FLIPPED ", flipped)
	print("SHOT_STACK_TEX_FACES ", view._face_tex.size() if view.get("_face_tex") != null else -1)
	print("SHOT_STACK_TEX_OK ", path)

	# Second angle
	view.nudge_camera_for_shot(0.9)
	for _i in 10:
		await process_frame
	var path2 := abs_out.path_join("stack_3d_faces.png")
	_save_shot(path2)
	print("SHOT_STACK_TEX_FACES_SHOT ", path2)
	quit(0)

func _save_shot(path: String) -> void:
	var tex = root.get_viewport().get_texture()
	var img = tex.get_image()
	img.save_png(path)
