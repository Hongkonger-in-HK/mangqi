## Capture cover menu + solo/duo/leaderboard/settings entry screenshots.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 800))
	get_root().size = Vector2i(1280, 800)
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var ps: PackedScene = load("res://scenes/main.tscn")
	var home: Node = ps.instantiate()
	get_root().add_child(home)
	for _i in 30:
		await process_frame

	if home.get("_bg_tex") == null or home._bg_tex.texture == null:
		push_error("COVER_BG_MISSING")
		quit(1)
		return
	print("COVER_BG_OK stretch=", home._bg_tex.stretch_mode)
	print("COVER_MENU=", home._cover_menu != null, " hotspots=", home._cover_menu.get_child_count() if home._cover_menu else 0)

	_shot(abs_out, "cover_menu_main.png")
	print("SHOT cover_menu_main.png")

	# Solo login
	home._on_cover_solo_game()
	for _i in 12:
		await process_frame
	_shot(abs_out, "cover_menu_solo_login.png")
	print("SHOT cover_menu_solo_login.png solo_vis=", home._solo_login_wrap.visible if home._solo_login_wrap else false)
	home._hide_solo_login()
	for _i in 6:
		await process_frame

	# Duo login
	home._on_cover_duo_game()
	for _i in 12:
		await process_frame
	_shot(abs_out, "cover_menu_duo_login.png")
	print("SHOT cover_menu_duo_login.png duo_vis=", home._duo_login_panel.visible if home._duo_login_panel else false)
	home._hide_duo_login()
	for _i in 6:
		await process_frame

	# Leaderboard (existing)
	home._on_open_leaderboard()
	for _i in 12:
		await process_frame
	_shot(abs_out, "cover_menu_leaderboard.png")
	print("SHOT cover_menu_leaderboard.png lb=", home._leaderboard_panel.visible)
	home._leaderboard_panel.visible = false

	# Settings (existing)
	home._on_open_settings()
	for _i in 12:
		await process_frame
	_shot(abs_out, "cover_menu_settings.png")
	print("SHOT cover_menu_settings.png set=", home._settings_panel.visible)

	print("SHOT_COVER_MENU_OK")
	quit(0)

func _shot(dir: String, name: String) -> void:
	var img: Image = get_root().get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(name))
