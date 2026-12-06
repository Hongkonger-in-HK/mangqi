## Capture Phase-2 home four-corner + setup cast shots.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(960, 640))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(home)
	for _i in 10:
		await process_frame

	# Default 金金 selected
	var p0 := abs_out.path_join("phase2_home_corners.png")
	get_root().get_viewport().get_texture().get_image().save_png(p0)
	print("SHOT_P2_HOME ", p0)

	home._select_character(MangqiCornerCast.Id.AJI)
	for _i in 4:
		await process_frame
	var p1 := abs_out.path_join("phase2_home_aji.png")
	get_root().get_viewport().get_texture().get_image().save_png(p1)
	print("SHOT_P2_AJI ", p1)

	# Logged-in + setup overlay with cast row
	home.accounts.current_player = {"username": "Demo", "rating": 1000}
	home._refresh_auth_ui()
	home._on_start()
	for _i in 8:
		await process_frame
	var p2 := abs_out.path_join("phase2_setup_cast.png")
	get_root().get_viewport().get_texture().get_image().save_png(p2)
	print("SHOT_P2_SETUP ", p2)

	# Match HUD with 阿雞 skill button
	home._setup_panel.visible = false
	home._select_character(MangqiCornerCast.Id.AJI)
	home._open_match_configured(
		MangqiMatchSession.AiLevel.EASY,
		MangqiMatchSession.Mode.PVAI,
		""
	)
	for _i in 12:
		await process_frame
	var p3 := abs_out.path_join("phase2_match_skill.png")
	get_root().get_viewport().get_texture().get_image().save_png(p3)
	print("SHOT_P2_MATCH ", p3)

	print("PHASE2_SHOTS_OK")
	quit(0)
