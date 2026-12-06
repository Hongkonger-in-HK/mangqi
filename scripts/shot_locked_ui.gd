## Viewport shots: Chinese setup difficulty, all-dark opening, draw-offer warning bar.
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
	home._setup_panel.visible = true
	home._setup_panel.move_to_front()
	for _j in 6:
		await process_frame
	var setup_path := abs_out.path_join("setup_diff_zh.png")
	var img: Image = get_root().get_viewport().get_texture().get_image()
	var err := img.save_png(setup_path)
	print("SHOT_SETUP ", setup_path, " err=", err)
	var texts := ""
	for i in home._setup_diff.item_count:
		texts += home._setup_diff.get_item_text(i) + ","
	print("SETUP_ITEMS ", texts, " hint=", home._setup_hidden_hint.text)
	home.queue_free()
	for _k in 2:
		await process_frame

	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(ui)
	for _a in 8:
		await process_frame
	ui._start_new(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	await process_frame
	var revealed: int = ui.session.rules.board.count_revealed()
	print("OPENING_REVEALED ", revealed)
	ui._refresh()
	for _b in 4:
		await process_frame
	var open_path := abs_out.path_join("opening_all_dark.png")
	img = get_root().get_viewport().get_texture().get_image()
	err = img.save_png(open_path)
	print("SHOT_OPEN ", open_path, " err=", err, " revealed=", revealed)

	ui.session.rules.draw_offer.non_capture_move_count = 40
	ui.session.rules.draw_offer.condition_met_count = 1
	ui._flash_warn_banner("和局警告（1/3）")
	ui._refresh()
	for _c in 4:
		await process_frame
	var warn_path := abs_out.path_join("draw_warning.png")
	img = get_root().get_viewport().get_texture().get_image()
	err = img.save_png(warn_path)
	print("SHOT_WARN ", warn_path, " err=", err, " bar=", ui._warn_bar.visible, " text=", ui._warn_label.text)
	if revealed != 0 or not ui._warn_bar.visible or ui._warn_label.text != "和局警告（1/3）":
		print("SHOT_LOCKED_FAIL")
		quit(1)
		return
	print("SHOT_LOCKED_OK")
	quit(0)
