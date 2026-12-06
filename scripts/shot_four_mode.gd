## Capture mode_select.png and four_opening.png from real UI nodes (same scenes as game).
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var home_script = load("res://scripts/ui/home_ui.gd")
	var home = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	await process_frame
	await process_frame
	# Login
	var ok: bool = home.accounts.login("shotcheck", "shotcheck")
	if not ok:
		ok = home.accounts.register("shotcheck", "shotcheck")
	if not ok:
		push_error("login failed")
		print("SHOT_FAIL_LOGIN")
		quit(1)
		return
	home._refresh_auth_ui()
	home._on_start()
	await process_frame
	await process_frame
	await process_frame
	# mode select visible
	if not home._mode_select_panel.visible:
		push_error("mode select not visible")
		print("SHOT_FAIL_MODE")
		quit(1)
		return
	await _save_viewport("res://Docs/screenshots/mode_select.png")
	print("SAVED mode_select.png")

	# Choose four mode → setup → start PvAI
	home._on_choose_four_mode()
	await process_frame
	await process_frame
	home._set_four_setup_mode(0)
	home._on_four_setup_start()
	# Wait for board to build / sync
	for i in 12:
		await process_frame
	if home._four_match_ui == null or not home._four_match_ui.visible:
		push_error("four match ui missing")
		print("SHOT_FAIL_FOUR")
		quit(1)
		return
	await _save_viewport("res://Docs/screenshots/four_opening.png")
	print("SAVED four_opening.png")
	await _save_viewport("res://Docs/screenshots/four_board_xing.png")
	print("SAVED four_board_xing.png")
	print("SHOT_FOUR_OK")
	quit(0)

func _save_viewport(path: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	# Viewport texture is flipped in Godot 4
	# keep native orientation from get_image()
	var abs_path := ProjectSettings.globalize_path(path)
	var err := img.save_png(abs_path)
	if err != OK:
		push_error("save failed %s err=%s" % [abs_path, err])
