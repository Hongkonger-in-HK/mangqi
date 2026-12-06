## Screenshots for HTML/Web phase-1: home, classic diff, four setup, kam setup.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _shot(path: String) -> void:
	await process_frame
	await process_frame
	var img: Image = get_root().get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("SHOT_WEB ", path, " err=", err)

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
	for _i in 10:
		await process_frame

	home.force_web_guest = true
	home._apply_web_ui_gates()
	if home.accounts:
		home.accounts.logout()
	home._show_home()
	for _i in 6:
		await process_frame
	await _shot(abs_out.path_join("web_home_cover.png"))

	home._on_cover_solo_game()
	for _i in 6:
		await process_frame
	# mode select — also save as modes proof
	await _shot(abs_out.path_join("web_mode_select_stereo_coming.png"))

	home._on_choose_classic_mode()
	for _i in 4:
		await process_frame
	if home._character_select_panel:
		home._character_select_panel.visible = false
	home._refresh_setup_diff_options()
	home._set_setup_mode(0)
	home._setup_panel.visible = true
	home._setup_panel.move_to_front()
	if home._setup_diff:
		home._setup_diff.show()
		home._setup_diff.select(1)  # Grok
		home._setup_diff.get_popup().popup()
		home._setup_diff.get_popup().position = Vector2i(520, 280)
	for _i in 6:
		await process_frame
	await _shot(abs_out.path_join("web_classic_diff_menu.png"))
	if home._setup_diff:
		home._setup_diff.get_popup().hide()

	home._setup_panel.visible = false
	home._refresh_four_diff_options()
	home._set_four_setup_mode(0)
	if home._four_setup_panel:
		home._four_setup_panel.visible = true
		home._four_setup_panel.move_to_front()
	for _i in 6:
		await process_frame
	await _shot(abs_out.path_join("web_four_setup.png"))

	if home._four_setup_panel:
		home._four_setup_panel.visible = false
	if home.has_method("_set_kam_setup_mode"):
		home.call("_set_kam_setup_mode", 0)
	home._refresh_kam_diff_options()
	if home._kam_setup_panel:
		home._kam_setup_panel.visible = true
		home._kam_setup_panel.move_to_front()
	for _i in 6:
		await process_frame
	await _shot(abs_out.path_join("web_kam_setup.png"))

	# Also open kam match for "開局" shot
	home._on_kam_setup_start()
	for _i in 10:
		await process_frame
	await _shot(abs_out.path_join("web_kam_opening.png"))

	print("SHOT_WEB_PHASE1_OK")
	quit(0)
