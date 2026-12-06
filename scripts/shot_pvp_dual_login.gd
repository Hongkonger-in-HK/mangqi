extends SceneTree
## Screenshots: classic/four/stack dual-login setup + simulated Elo result overlay.
func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ps: PackedScene = load("res://scenes/main.tscn")
	var root_n: Node = ps.instantiate()
	root.add_child(root_n)
	await process_frame
	await process_frame
	var home: Node = root_n
	# Find home_ui (main root is home)
	if not home.has_method("_set_mode") and home.get_child_count() > 0:
		for c in home.get_children():
			if c.has_method("_set_mode"):
				home = c
				break
	var ok: bool = home.accounts.login("shotcheck", "shotcheck")
	if not ok:
		home.accounts.register("shotcheck", "shotcheck")
		home.accounts.login("shotcheck", "shotcheck")
	# ensure second account
	if not home.accounts.try_verify_credentials("12345", "12345"):
		home.accounts.register("12345", "12345")
		home.accounts.login("shotcheck", "shotcheck")
	if home.has_method("_refresh_logged_in_ui"):
		home._refresh_logged_in_ui()
	elif home.has_method("_update_logged_ui"):
		home._update_logged_ui()
	# force logged UI
	if home.get("_logged_box") != null:
		home._logged_box.visible = true
	if home.get("_auth_box") != null:
		home._auth_box.visible = false
	if home.get("_user_label") != null:
		home._user_label.text = "shotcheck"
	if home.get("_rating_label") != null:
		home._rating_label.text = "積分：%d" % int(home.accounts.current_player["rating"])
	await process_frame

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://Docs/screenshots"))

	# --- Classic PvP setup ---
	home.selected_character_id = MangqiCornerCast.Id.JINJIN
	home.selected_character_b_id = MangqiCornerCast.Id.AJI
	if home._character_select_panel:
		home._character_select_panel.visible = false
	if home._mode_select_panel:
		home._mode_select_panel.visible = false
	home._set_setup_mode(1)
	home._setup_b_user.text = "12345"
	home._setup_b_pass.text = "12345"
	home._setup_panel.visible = true
	home._setup_panel.move_to_front()
	await process_frame
	await process_frame
	_shot("pvp_dual_login_classic.png")

	home._setup_panel.visible = false

	# --- Four multi-seat setup ---
	home._set_four_setup_mode(1)
	home._four_setup_b_user.text = "12345"
	home._four_setup_b_pass.text = "12345"
	if home._four_setup_seat2_user:
		home._four_setup_seat2_user.text = ""
		home._four_setup_seat2_pass.text = ""
	if home._four_setup_seat3_user:
		home._four_setup_seat3_user.text = ""
		home._four_setup_seat3_pass.text = ""
	home._four_setup_panel.visible = true
	home._four_setup_panel.move_to_front()
	await process_frame
	await process_frame
	_shot("pvp_dual_login_four_seats.png")

	# fill 4 seats for second shot if we have more accounts
	for pair in [["abc123", "abc123"], ["uicopy", "uicopy"]]:
		if not home.accounts.try_verify_credentials(pair[0], pair[1]):
			home.accounts.register(pair[0], pair[1])
	home.accounts.login("shotcheck", "shotcheck")
	home._four_setup_seat2_user.text = "abc123"
	home._four_setup_seat2_pass.text = "abc123"
	home._four_setup_seat3_user.text = "uicopy"
	home._four_setup_seat3_pass.text = "uicopy"
	await process_frame
	_shot("pvp_four_4player_login.png")
	home._four_setup_panel.visible = false

	# --- Stack hotseat ---
	home._set_stack_setup_mode(1)
	if home._stack_setup_b_user:
		home._stack_setup_b_user.text = "12345"
		home._stack_setup_b_pass.text = "12345"
	home._stack_setup_panel.visible = true
	home._stack_setup_panel.move_to_front()
	await process_frame
	await process_frame
	_shot("pvp_dual_login_stack.png")
	home._stack_setup_panel.visible = false

	# --- Simulated Elo result overlay (classic-style via end overlay) ---
	var overlay := MangqiEndOverlay.new()
	root.add_child(overlay)
	overlay.show_result(
		MangqiEndOverlay.Kind.PVP_WIN,
		"shotcheck 贏了！",
		"shotcheck +13→1113 ｜ 12345 -13→1023"
	)
	await process_frame
	await process_frame
	_shot("pvp_elo_result_overlay.png")

	# --- Log AI cast reroll variance ---
	var seen := {}
	for i in 12:
		var ids: Array = [MangqiCornerCast.Id.JINJIN, -1, MangqiCornerCast.Id.LONGGE, -1]
		var remain: Array = []
		for e in MangqiCornerCast.catalog():
			var cid: int = int(e["id"])
			if cid not in ids:
				remain.append(cid)
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var a: int = int(remain[rng.randi_range(0, remain.size() - 1)])
		remain.erase(a)
		var b: int = int(remain[rng.randi_range(0, remain.size() - 1)])
		var key := "%s/%s" % [MangqiCornerCast.display_name(a), MangqiCornerCast.display_name(b)]
		seen[key] = true
	print("AI_CAST_VARIANCE=", seen.keys())
	print("SHOT_PVP_DUAL_OK")
	quit(0)

func _shot(name: String) -> void:
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://Docs/screenshots/%s" % name)
	img.save_png(path)
	print("WROTE ", path)
