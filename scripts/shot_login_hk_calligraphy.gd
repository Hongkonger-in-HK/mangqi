## Capture login screen with HK calligraphy bg → Docs/screenshots/login_hk_calligraphy.png
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 800))
	get_root().size = Vector2i(1280, 800)
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(home)

	for _i in 20:
		await process_frame

	var path := abs_out.path_join("login_hk_calligraphy.png")
	var img: Image = get_root().get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT_LOGIN_HK ", path, " size=", img.get_width(), "x", img.get_height())
	var bg_ok := home._bg_tex != null and home._bg_tex.texture != null
	print("LOGIN_BG_OK=", bg_ok, " stretch=", home._bg_tex.stretch_mode if home._bg_tex else -1)
	if not bg_ok:
		push_error("LOGIN_BG_MISSING")
		quit(1)
		return
	quit(0)
