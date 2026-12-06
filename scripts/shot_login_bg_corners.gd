## Capture redesigned login/home with corner background art → Docs/screenshots/login_bg_corners.png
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
	for _i in 12:
		await process_frame

	# Home artwork is decorative; there is no corner selection/highlight.
	var p0 := abs_out.path_join("login_bg_corners.png")
	get_root().get_viewport().get_texture().get_image().save_png(p0)
	print("SHOT_LOGIN_BG ", p0)

	# Also refresh style_c_home to match new layout
	var p1 := abs_out.path_join("style_c_home.png")
	get_root().get_viewport().get_texture().get_image().save_png(p1)
	print("SHOT_STYLE_C_HOME ", p1)

	home._select_character(MangqiCornerCast.Id.AJI)
	for _i in 4:
		await process_frame
	var p2 := abs_out.path_join("phase2_home_aji.png")
	get_root().get_viewport().get_texture().get_image().save_png(p2)
	print("SHOT_P2_AJI ", p2)

	home._select_character(MangqiCornerCast.Id.JINJIN)
	for _i in 4:
		await process_frame
	var p3 := abs_out.path_join("phase2_home_corners.png")
	get_root().get_viewport().get_texture().get_image().save_png(p3)
	print("SHOT_P2_HOME ", p3)

	var bg_ok := home._bg_tex != null and home._bg_tex.texture != null
	print("BG_TEX_OK=", bg_ok)
	print("LOGIN_BG_SHOTS_OK")
	if not bg_ok:
		quit(1)
		return
	quit(0)
