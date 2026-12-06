## Capture the dedicated post-login character selection screen.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(960, 640))
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(home)
	for _i in 8:
		await process_frame
	# The screenshot represents the first screen after a successful login.
	home.accounts.current_player = {"username": "Demo", "rating": 1000}
	home._refresh_auth_ui()
	home._on_start()
	for _i in 8:
		await process_frame
	var out_dir := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var out := out_dir.path_join("skill_select.png")
	get_root().get_viewport().get_texture().get_image().save_png(out)
	print("SKILL_SELECT_SHOT ", out)
	quit(0)
