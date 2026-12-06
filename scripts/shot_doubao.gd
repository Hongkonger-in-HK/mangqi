## Screenshots: classic setup with 豆包 + one in-match ply vs 豆包.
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
	home.accounts.current_player = {"username": "shot", "rating": 1600}
	home._home_root.visible = false
	home._character_select_panel.visible = false
	home._refresh_setup_diff_options()
	home._set_setup_mode(0)
	# Select 豆包 (id 4)
	for i in home._setup_diff.item_count:
		if home._setup_diff.get_item_id(i) == 4:
			home._setup_diff.select(i)
			break
	home._setup_panel.visible = true
	home._setup_panel.move_to_front()
	for _j in 6:
		await process_frame
	var setup_path := abs_out.path_join("doubao_v2_setup_menu.png")
	var img: Image = get_root().get_viewport().get_texture().get_image()
	var err := img.save_png(setup_path)
	var texts := ""
	for i in home._setup_diff.item_count:
		texts += home._setup_diff.get_item_text(i) + ","
	print("SHOT_DOUBAO_SETUP ", setup_path, " err=", err, " items=", texts, " selected=", home._setup_diff.get_item_text(home._setup_diff.selected))
	home.queue_free()
	for _k in 2:
		await process_frame

	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(ui)
	for _a in 8:
		await process_frame
	ui._start_new(MangqiMatchSession.AiLevel.DOUBAO, MangqiMatchSession.Mode.PVAI)
	await process_frame
	var legal: Array = ui.session.rules.get_legal_moves()
	if legal.is_empty():
		print("SHOT_DOUBAO_FAIL no legal")
		quit(1)
		return
	ui.session.try_player_move(legal[0])
	ui._refresh()
	for _b in 2:
		await process_frame
	if ui.session.needs_ai_move():
		ui.session.request_ai_move()
		ui._refresh()
	for _c in 6:
		await process_frame
	var match_path := abs_out.path_join("doubao_v2_in_match_ply.png")
	img = get_root().get_viewport().get_texture().get_image()
	err = img.save_png(match_path)
	print("SHOT_DOUBAO_MATCH ", match_path, " err=", err, " plies=", ui.session.rules.plies_played, " ai=", ui.session.ai_level_label())
	print("SHOT_DOUBAO_OK")
	quit(0)
