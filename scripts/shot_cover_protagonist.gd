## Capture settings→變更主角 picker + cover after non-jinjin apply.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 800))
	get_root().size = Vector2i(1280, 800)
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	# Reset pref so boot starts as 金金, then we switch
	var cfg := ConfigFile.new()
	cfg.set_value("cover", "protagonist_id", MangqiCornerCast.Id.JINJIN)
	cfg.save("user://mangqi_ui.cfg")

	var ps: PackedScene = load("res://scenes/main.tscn")
	var home: Node = ps.instantiate()
	get_root().add_child(home)
	for _i in 40:
		await process_frame

	if home.get("_bg_tex") == null or home._bg_tex.texture == null:
		push_error("COVER_BG_MISSING")
		quit(1)
		return
	if int(home._cover_protagonist_id) != MangqiCornerCast.Id.JINJIN:
		push_error("EXPECT_JINJIN_DEFAULT got=%s" % home._cover_protagonist_id)
		quit(1)
		return
	if home._cover_menu == null or home._cover_menu.get_child_count() != 3:
		push_error("COVER_HOTSPOTS_CHANGED count=%s" % (home._cover_menu.get_child_count() if home._cover_menu else -1))
		quit(1)
		return
	print("COVER_DEFAULT_JINJIN ok hotspots=3")

	home._on_open_settings()
	for _i in 12:
		await process_frame
	_shot(abs_out, "cover_settings_with_protagonist_btn.png")
	print("SHOT cover_settings_with_protagonist_btn.png")

	home._on_open_protagonist_picker()
	for _i in 16:
		await process_frame
	if home._protagonist_panel == null or not home._protagonist_panel.visible:
		push_error("PROTAGONIST_PANEL_MISSING")
		quit(1)
		return
	_shot(abs_out, "cover_protagonist_picker.png")
	print("SHOT cover_protagonist_picker.png cards=", home._protagonist_cards.size())

	# Apply 阿雞 (non-金金)
	home._on_pick_cover_protagonist(MangqiCornerCast.Id.AJI)
	for _i in 10:
		await process_frame
	if int(home._cover_protagonist_id) != MangqiCornerCast.Id.AJI:
		push_error("APPLY_AJI_FAIL")
		quit(1)
		return
	# Persist check
	var cfg2 := ConfigFile.new()
	var err := cfg2.load("user://mangqi_ui.cfg")
	if err != OK or int(cfg2.get_value("cover", "protagonist_id", -1)) != MangqiCornerCast.Id.AJI:
		push_error("PERSIST_FAIL err=%s val=%s" % [err, cfg2.get_value("cover", "protagonist_id", -1)])
		quit(1)
		return
	print("PERSIST_OK cover/protagonist_id=", MangqiCornerCast.Id.AJI)

	home._show_home()
	for _i in 16:
		await process_frame
	_shot(abs_out, "cover_after_aji.png")
	print("SHOT cover_after_aji.png")

	# Also apply 樂天 briefly for second non-jinjin cover
	home._apply_cover_protagonist(MangqiCornerCast.Id.LETIAN, true)
	home._show_home()
	for _i in 12:
		await process_frame
	_shot(abs_out, "cover_after_letian.png")
	print("SHOT cover_after_letian.png")

	# Hotspots still 3 and same names
	var names: Array = []
	for c in home._cover_menu.get_children():
		names.append(str(c.tooltip_text))
	if names != ["開始遊戲", "排行榜", "設定"]:
		push_error("HOTSPOT_LABELS_CHANGED %s" % str(names))
		quit(1)
		return

	print("SHOT_COVER_PROTAGONIST_OK")
	quit(0)

func _shot(dir: String, name: String) -> void:
	var img: Image = get_root().get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(name))
