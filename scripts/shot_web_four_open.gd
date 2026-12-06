extends SceneTree
func _init() -> void:
	call_deferred("_run")
func _run() -> void:
	get_root().size = Vector2i(1280, 800)
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(home)
	for _i in 8:
		await process_frame
	home.force_web_guest = true
	home._apply_web_ui_gates()
	if home.accounts:
		home.accounts.logout()
	home._open_mode_select_from_cover()
	home._on_choose_four_mode()
	await process_frame
	home._set_four_setup_mode(0)
	home._on_four_setup_start()
	for _i in 6:
		await process_frame
	# Human picks for seats 0 and 2; AI auto for 1 and 3
	var guard := 0
	while home._four_cast_panel and home._four_cast_panel.visible and guard < 12:
		guard += 1
		await process_frame
		await process_frame
		if home._four_cast_step_is_ai():
			await process_frame
			await process_frame
			continue
		var used: Array = home._four_cast_ids
		for e in MangqiCornerCast.catalog():
			var cid: int = int(e["id"])
			if cid not in used:
				home._four_cast_choose(cid)
				break
		for _j in 4:
			await process_frame
	for _i in 12:
		await process_frame
	var path := abs_out.path_join("web_four_opening.png")
	get_root().get_viewport().get_texture().get_image().save_png(path)
	var four_ok: bool = home._four_match_ui != null and home._four_match_ui.visible
	print("SHOT_WEB_FOUR_OPEN ", path, " four_match=", four_ok)
	quit(0 if four_ok else 1)
