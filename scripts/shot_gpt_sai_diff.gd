## Screenshot: classic setup difficulty dropdown GPT/Grok/Sai/Gemini（無隱藏／無豆包）.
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
	home._refresh_setup_diff_options()
	home._set_setup_mode(0)
	home._setup_panel.visible = true
	home._setup_panel.move_to_front()
	if home._setup_diff:
		home._setup_diff.show()
		home._setup_diff.select(0)
	for _j in 8:
		await process_frame
	if home._setup_diff:
		home._setup_diff.get_popup().popup()
		home._setup_diff.get_popup().position = Vector2i(520, 280)
	for _k in 6:
		await process_frame
	var classic_path := abs_out.path_join("classic_diff_dropdown_no_hidden.png")
	var img: Image = get_root().get_viewport().get_texture().get_image()
	var err := img.save_png(classic_path)
	var texts := []
	for i in home._setup_diff.item_count:
		texts.append(home._setup_diff.get_item_text(i))
	# also keep prior named shot for continuity
	var legacy := abs_out.path_join("gpt_sai_classic_diff_dropdown.png")
	img.save_png(legacy)
	print("SHOT_CLASSIC_NO_HIDDEN ", classic_path, " err=", err, " items=", texts)

	if home._setup_diff:
		home._setup_diff.get_popup().hide()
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
	var four_path := abs_out.path_join("gpt_sai_four_diff_dropdown.png")
	img = get_root().get_viewport().get_texture().get_image()
	err = img.save_png(four_path)
	var ftexts := []
	if home._four_setup_diff:
		for i in home._four_setup_diff.item_count:
			ftexts.append(home._four_setup_diff.get_item_text(i))
	print("SHOT_GPT_SAI_FOUR ", four_path, " err=", err, " items=", ftexts)
	print("SHOT_GPT_SAI_OK")
	quit(0)
