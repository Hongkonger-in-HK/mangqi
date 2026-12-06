## 任務 C 截圖：force_web_guest 主畫面立體可點＋立體開局一幀
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SHOT_WEB_STACK_OPEN_BEGIN")
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 10:
		await process_frame

	home.force_web_guest = true
	home._apply_web_ui_gates()
	if home.accounts != null:
		home.accounts.logout()
	home._refresh_auth_ui()
	home._open_mode_select_from_cover()
	for _i in 10:
		await process_frame
	if home._mode_select_panel:
		home._mode_select_panel.move_to_front()
	for _i in 6:
		await process_frame

	var select_path := abs_out.path_join("web_stack_mode_select_20261109.png")
	_save_shot(select_path)
	print("SHOT_WEB_STACK_SELECT ", select_path)

	home.selected_character_id = MangqiCornerCast.Id.AJI
	home._on_choose_stack_mode()
	for _i in 8:
		await process_frame
	home._set_stack_setup_mode(0)
	home._on_stack_setup_start()
	for _i in 30:
		await process_frame

	var match_path := abs_out.path_join("web_stack_match_open_20261109.png")
	_save_shot(match_path)
	print("SHOT_WEB_STACK_MATCH ", match_path)
	print("SHOT_WEB_STACK_OPEN_OK")
	quit(0)

func _save_shot(path: String) -> void:
	var tex = root.get_viewport().get_texture()
	var img = tex.get_image()
	img.save_png(path)
