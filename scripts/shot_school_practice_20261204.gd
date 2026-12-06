extends SceneTree
const OUT := "/workspace/mangqi-ux16-strip-notes-20261203/shots-school-20261204"
const VP := Vector2i(1280, 720)

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var cfg := ConfigFile.new()
	cfg.set_value("eligibility", "won_xuejie", false)
	cfg.set_value("eligibility", "won_quangang", false)
	cfg.set_value("eligibility", "won_guoji", false)
	cfg.set_value("active", "active", false)
	cfg.save("user://mangqi_tournament.cfg")
	await _vp()
	var flow_script: Script = load("res://scripts/ui/home_flow.gd")
	var flow: Control = flow_script.new()
	flow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(flow)
	for i in 16: await process_frame
	await _vp()
	var tour = flow.debug_tournament()
	tour.start_event(0, 0)
	tour.record_result(MangqiTournamentProgress.GameResult.LOSS)
	flow.debug_show_map()
	for i in 10: await process_frame
	flow.debug_open_school()
	for i in 12: await process_frame
	print("SHOT1 screen=", flow._screen, " notice=", flow.debug_notice_text())
	await _cap("01_school_open_during_xuejie.png")
	flow.debug_set_player(0)
	flow._on_mode(0)
	flow.debug_open_char()
	for i in 6: await process_frame
	if flow._picked.is_empty():
		flow.debug_select_char(0)
	flow.debug_start_match()
	for i in 80:
		await process_frame
		if flow._battle_home: break
	for i in 12: await process_frame
	await _cap("02_school_classic_computer_no_hud.png")
	if flow._battle_home and flow._battle_home.get("_match_ui"):
		var ui = flow._battle_home._match_ui
		print("SHOT2 opp=", (ui._name_right.text if ui._name_right else ""), " hud=", (ui._tour_hud.visible if ui._tour_hud else false))
	flow.debug_return_from_match()
	for i in 8: await process_frame
	flow.debug_show_map()
	for i in 8: await process_frame
	flow.debug_press_tournament(0)
	for i in 12: await process_frame
	print("SHOT3 banner=", flow.debug_tour_banner_text(), " screen=", flow._screen)
	await _cap("03_continue_xuejie_game2.png")
	print("SHOT_SCHOOL_PRACTICE_20261204_OK")
	quit(0)

func _vp() -> void:
	var win := root as Window
	if win:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		win.content_scale_size = Vector2i(0, 0)
		win.size = VP
	root.size = VP
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(VP)
	DisplayServer.window_set_position(Vector2i(0, 0))
	for i in 8: await process_frame

func _cap(name: String) -> void:
	for i in 4: await process_frame
	var path := OUT.path_join(name)
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", name, " ", img.get_width(), "x", img.get_height(), " bytes=", FileAccess.get_file_as_bytes(path).size())
