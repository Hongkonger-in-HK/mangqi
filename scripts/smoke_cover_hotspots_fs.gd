extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 800))
	get_root().size = Vector2i(1280, 800)
	var cfg := ConfigFile.new()
	cfg.set_value("cover", "protagonist_id", MangqiCornerCast.Id.JINJIN)
	cfg.save("user://mangqi_ui.cfg")
	var home: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(home)
	for _i in 40:
		await process_frame

	print("HS=", home.COVER_HOTSPOTS)
	print("stretch=", home._bg_tex.stretch_mode, " tex=", home._bg_tex.texture.get_size())

	# Click settings hotspot center via pressed signal path
	var kids: Array = home._cover_menu.get_children()
	kids[2].pressed.emit()
	for _i in 12:
		await process_frame
	if not home._settings_panel.visible:
		push_error("SETTINGS_CLICK_FAIL")
		quit(1)
		return
	print("SETTINGS_CLICK_OK")
	home._settings_panel.visible = false

	kids[1].pressed.emit()
	for _i in 12:
		await process_frame
	if not home._leaderboard_panel.visible:
		push_error("LEADERBOARD_CLICK_FAIL")
		quit(1)
		return
	print("LEADERBOARD_CLICK_OK")
	home._leaderboard_panel.visible = false

	kids[0].pressed.emit()
	for _i in 12:
		await process_frame
	if home._solo_login_wrap == null or not home._solo_login_wrap.visible:
		push_error("START_CLICK_FAIL")
		quit(1)
		return
	print("START_CLICK_OK")
	print("SMOKE_COVER_HOTSPOTS_FS_OK")
	quit(0)
