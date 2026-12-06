## Screenshots: approved login art, skill-select cards, in-match 窺車.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(960, 640))
	var out_dir := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(out_dir)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(home)
	for _i in 10:
		await process_frame
	var login_path := out_dir.path_join("login_bg_corners.png")
	get_root().get_viewport().get_texture().get_image().save_png(login_path)
	print("SHOT_LOGIN ", login_path)

	home.accounts.current_player = {"username": "Demo", "rating": 1000}
	home._refresh_auth_ui()
	home._on_start()
	for _i in 8:
		await process_frame
	var skill_path := out_dir.path_join("skill_select.png")
	get_root().get_viewport().get_texture().get_image().save_png(skill_path)
	print("SHOT_SKILL_SELECT ", skill_path)

	home.queue_free()
	for _i in 3:
		await process_frame

	var main_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = main_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(ui)
	for _i in 6:
		await process_frame
	ui.configure_character(MangqiCornerCast.Id.AJI)
	ui.start_configured_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI, "")
	for _i in 4:
		await process_frame
	ui._on_skill_pressed()
	for _i in 6:
		await process_frame
	var match_path := out_dir.path_join("skill_inmatch_peek.png")
	get_root().get_viewport().get_texture().get_image().save_png(match_path)
	print("SHOT_INMATCH ", match_path)
	var peek_ok: bool = ui.session != null and ui.session.skills != null and ui.session.skills.peeked_cell is Vector2i
	print("PEEK_MARKED=", peek_ok, " STATUS=", ui._status.text if ui._status else "")
	if not peek_ok:
		quit(1)
		return
	print("APPROVED_SKILL_SHOTS_OK")
	quit(0)
