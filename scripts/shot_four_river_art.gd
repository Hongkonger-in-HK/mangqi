## Desktop proof: four opening with 楚河/漢界 art; pieces on half-board cells.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	get_root().size = Vector2i(1280, 800)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(Vector2i(1280, 800))
	DisplayServer.window_set_position(Vector2i(0, 0))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(home)
	for _i in 10:
		await process_frame
	var ok: bool = home.accounts.login("shotcheck", "shotcheck")
	if not ok:
		ok = home.accounts.register("shotcheck", "shotcheck")
	if not ok:
		print("SHOT_FAIL_LOGIN")
		quit(1)
		return
	home._refresh_auth_ui()
	var cast_ids: Array = [
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.LETIAN,
		MangqiCornerCast.Id.LONGGE,
	]
	home._open_four_match(
		MangqiFourMatchSession.AiLevel.EASY,
		MangqiFourMatchSession.Mode.PVAI,
		"",
		cast_ids
	)
	for _n in 20:
		await process_frame
	var ui: Control = home._four_match_ui
	if ui == null or not ui.visible or ui._board == null:
		print("SHOT_FAIL_FOUR")
		quit(1)
		return
	if ui._ai_timer:
		ui._ai_timer.stop()
	var label := str(ui.session.rules.divider_label)
	ui._board.set_river_divider(true, label)
	ui._refresh()
	for _w in 6:
		await process_frame
	var tex: Texture2D = ui._board._board_tex.texture if ui._board._board_tex != null else null
	var bp := str(tex.resource_path) if tex != null else ""
	print("FOUR_OPEN label=", label, " board_path=", bp, " river=", ui._board._river_enabled)
	if tex == null or bp.find("board-4x8") >= 0:
		print("SHOT_FAIL_ART path=", bp)
		quit(1)
		return
	if not (bp.ends_with("board-4p-chuhe.png") or bp.ends_with("board-4p-hanjie.png") or bp.find("board-4p-") >= 0):
		var want: String = ui._board.FOUR_BOARD_HAN if label == "漢界" else ui._board.FOUR_BOARD_CHU
		if tex != ui._board._load_tex(want):
			print("SHOT_FAIL_ART_PATH path=", bp, " want=", want)
			quit(1)
			return
	var out0 := "res://Docs/screenshots/four_river_opening.png"
	await _save_viewport(out0)
	print("SAVED ", out0)
	for force_label in ["楚河", "漢界"]:
		ui._board.set_river_divider(true, force_label)
		ui._refresh()
		for _f in 4:
			await process_frame
		var tag := "hanjie" if force_label == "漢界" else "chuhe"
		var out2 := "res://Docs/screenshots/four_river_opening_%s.png" % tag
		await _save_viewport(out2)
		print("SAVED ", out2, " label=", force_label, " path=", str(ui._board._board_tex.texture.resource_path))
	print("SHOT_FOUR_RIVER_ART_OK")
	quit(0)

func _save_viewport(path: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	var abs_path := ProjectSettings.globalize_path(path)
	var err := img.save_png(abs_path)
	if err != OK:
		push_error("save failed %s err=%s" % [abs_path, err])
