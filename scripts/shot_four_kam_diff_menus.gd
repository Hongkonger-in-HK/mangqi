## Screenshot: four (5, no hidden) + kam (3) difficulty dropdowns.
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
	if home._character_select_panel:
		home._character_select_panel.visible = false
	if home._setup_panel:
		home._setup_panel.visible = false

	home._refresh_four_diff_options()
	if home._four_setup_panel:
		home._four_setup_panel.visible = true
		home._four_setup_panel.move_to_front()
	if home._four_setup_diff:
		home._four_setup_diff.select(0)
		home._four_setup_diff.get_popup().popup()
		home._four_setup_diff.get_popup().position = Vector2i(520, 280)
	for _m in 6:
		await process_frame
	var four_path := abs_out.path_join("four_diff_dropdown_no_hidden.png")
	var img: Image = get_root().get_viewport().get_texture().get_image()
	var err := img.save_png(four_path)
	var ftexts := []
	if home._four_setup_diff:
		for i in home._four_setup_diff.item_count:
			ftexts.append(home._four_setup_diff.get_item_text(i))
	print("SHOT_FOUR_DIFF ", four_path, " err=", err, " items=", ftexts)

	if home._four_setup_diff:
		home._four_setup_diff.get_popup().hide()
	if home._four_setup_panel:
		home._four_setup_panel.visible = false

	home._refresh_kam_diff_options()
	if home._kam_setup_panel:
		home._kam_setup_panel.visible = true
		home._kam_setup_panel.move_to_front()
	if home._kam_setup_diff:
		home._kam_setup_diff.select(0)
		home._kam_setup_diff.get_popup().popup()
		home._kam_setup_diff.get_popup().position = Vector2i(520, 280)
	for _n in 6:
		await process_frame
	var kam_path := abs_out.path_join("kam_diff_dropdown_no_hidden.png")
	img = get_root().get_viewport().get_texture().get_image()
	err = img.save_png(kam_path)
	var ktexts := []
	if home._kam_setup_diff:
		for i in home._kam_setup_diff.item_count:
			ktexts.append(home._kam_setup_diff.get_item_text(i))
	print("SHOT_KAM_DIFF ", kam_path, " err=", err, " items=", ktexts)
	print("SHOT_FOUR_KAM_DIFF_OK")
	quit(0)
