## Screenshot: classic setup menu with default Grok selected.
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
	home.accounts.current_player = {"username": "shot", "rating": 1000}
	home._home_root.visible = false
	home._character_select_panel.visible = false
	home._refresh_setup_diff_options()
	home._set_setup_mode(0)
	# Do NOT force-select: default must already be Grok
	home._setup_panel.visible = true
	home._setup_panel.move_to_front()
	for _j in 6:
		await process_frame
	if home._setup_diff.has_method("show_popup"):
		home._setup_diff.show_popup()
	for _j2 in 4:
		await process_frame
	var setup_path := abs_out.path_join("elo_default_grok_setup_menu.png")
	var img: Image = get_root().get_viewport().get_texture().get_image()
	var err := img.save_png(setup_path)
	var selected: String = home._setup_diff.get_item_text(home._setup_diff.selected)
	var sid: int = home._setup_diff.get_selected_id()
	print("SHOT_ELO_DEFAULT_GROK ", setup_path, " err=", err, " selected=", selected, " id=", sid)
	if selected != "Grok" or sid != 1 or err != OK:
		print("SHOT_ELO_DEFAULT_GROK_FAIL")
		quit(1)
		return
	print("SHOT_ELO_DEFAULT_GROK_OK")
	quit(0)
