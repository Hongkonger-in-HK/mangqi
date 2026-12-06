## Screenshots: king mode (test) on mode select + sai in-match.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SHOT_KING_BEGIN")
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 8:
		await process_frame
	print("SHOT_KING_HOME_READY")

	var ok: bool = home.accounts.login("shotcheck", "shotcheck")
	if not ok:
		ok = home.accounts.register("shotcheck", "shotcheck")
	if not ok:
		# fallback guest-like: register unique
		ok = home.accounts.register("kingshot", "kingshot")
		if ok:
			home.accounts.login("kingshot", "kingshot")
	if not home.accounts.is_logged_in():
		push_error("login failed")
		print("SHOT_KING_FAIL_LOGIN")
		quit(1)
		return
	print("SHOT_KING_LOGGED_IN")

	# Hide formal challenge if any
	if home._sai_challenge_panel:
		home._sai_challenge_panel.visible = false
	home._refresh_auth_ui()
	home._on_start()
	for _i in 12:
		await process_frame
	if home._sai_challenge_panel:
		home._sai_challenge_panel.visible = false
	if home._mode_select_panel == null:
		push_error("no mode panel")
		print("SHOT_KING_FAIL_MODE")
		quit(1)
		return
	home._mode_select_panel.visible = true
	home._mode_select_panel.move_to_front()
	for _i in 6:
		await process_frame

	var select_path := abs_out.path_join("king_mode_select.png")
	var tex = root.get_viewport().get_texture()
	if tex == null:
		push_error("viewport texture null on select")
		print("SHOT_KING_FAIL_TEX_SELECT")
		quit(1)
		return
	var img = tex.get_image()
	if img == null:
		push_error("image null on select")
		print("SHOT_KING_FAIL_IMG_SELECT")
		quit(1)
		return
	img.save_png(select_path)
	print("SHOT_KING_SELECT ", select_path)

	var before_trig: Array = home.accounts.get_sai_triggered()
	home._on_choose_king_test_mode()
	for _i in 20:
		await process_frame

	if home._match_ui == null or home._match_ui.session == null:
		push_error("match missing")
		print("SHOT_KING_FAIL_MATCH")
		quit(1)
		return
	var session = home._match_ui.session
	if session.ai_level != MangqiMatchSession.AiLevel.SAI or session.ai_display_name != "sai":
		push_error("not sai match")
		print("SHOT_KING_FAIL_SAI")
		quit(1)
		return
	var after_trig: Array = home.accounts.get_sai_triggered()
	if after_trig.size() != before_trig.size():
		push_error("threshold consumed in test mode")
		print("SHOT_KING_FAIL_TRIGGERED")
		quit(1)
		return

	var match_path := abs_out.path_join("king_mode_match.png")
	var tex2 = root.get_viewport().get_texture()
	if tex2 == null:
		push_error("viewport texture null on match")
		print("SHOT_KING_FAIL_TEX_MATCH")
		quit(1)
		return
	var img2 = tex2.get_image()
	if img2 == null:
		push_error("image null on match")
		print("SHOT_KING_FAIL_IMG_MATCH")
		quit(1)
		return
	img2.save_png(match_path)
	print("SHOT_KING_MATCH ", match_path)
	print("SHOT_KING_OK")
	quit(0)
