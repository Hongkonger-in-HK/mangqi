## Capture redesigned shan-shui login → Docs/screenshots/login_shan_xing3.png
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(home)
	for _i in 16:
		await process_frame

	var out := abs_out.path_join("login_shan_xing3.png")
	get_root().get_viewport().get_texture().get_image().save_png(out)
	print("SHOT_LOGIN_SHAN ", out)

	var bg_ok := home._bg_tex != null and home._bg_tex.texture != null
	print("BG_TEX_OK=", bg_ok)
	print("PANEL_VISIBLE=", home._auth_box != null and home._auth_box.visible)
	print("START_TEXT=", home._start_btn.text if home._start_btn else "")
	if not bg_ok:
		quit(1)
		return
	quit(0)
