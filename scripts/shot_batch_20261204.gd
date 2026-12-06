## xvfb screenshots for batch A–G. Run WITHOUT --headless.
## env -u DISPLAY LIBGL_ALWAYS_SOFTWARE=1 xvfb-run --auto-servernum --server-args="-screen 0 1920x1080x24"
extends SceneTree

const OUT := "/workspace/mangqi-ux16-strip-notes-20261203/shots-batch-20261204"
const VP := Vector2i(1280, 720)
const USER_CFG := "user://mangqi_tournament.cfg"
const HUD := "學界賽  0勝  1／4  經典"

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_seed_cfg()
	await _apply_vp(VP)

	await _shot_c_school_block()
	await _shot_ab_four_seats()
	await _shot_d_four_modes()
	await _shot_g_return_confirm()
	await _shot_f_stack_no_back()
	await _shot_e_stack_error()

	print("SHOT_BATCH_20261204_OK")
	quit(0)


func _seed_cfg() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("eligibility", "won_xuejie", false)
	cfg.set_value("eligibility", "won_quangang", false)
	cfg.set_value("eligibility", "won_guoji", false)
	cfg.set_value("active", "active", false)
	cfg.save(USER_CFG)


func _shot_c_school_block() -> void:
	var flow: Control = _make_flow()
	await _wait(16)
	await _apply_vp(VP)
	var tour: MangqiTournamentProgress = flow.debug_tournament()
	tour.start_event(0, 0)
	flow.debug_show_map()
	await _wait(10)
	flow.debug_open_school()
	await _wait(12)
	print("SHOT_C_SCREEN=", flow._screen, " NOTICE=", flow.debug_notice_text(), " VISIBLE=", flow.debug_notice_visible())
	await _capture("C_school_blocked_notice.png")
	flow.debug_dismiss_notice()
	flow.debug_press_tournament(0)
	await _wait(12)
	print("SHOT_C_CONTINUE_SCREEN=", flow._screen, " CONTINUING=", flow._tour_continuing)
	await _capture("C_continue_char.png")
	flow.queue_free()
	await _wait(8)


func _shot_ab_four_seats() -> void:
	var four_script: Script = load("res://scripts/ui/four_main_ui.gd")
	var four = four_script.new()
	four.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(four)
	await _wait(8)
	four.configure_tournament(true)
	four.configure_tournament_opponents(PackedStringArray(["國際01", "國際10"]))
	if four.has_method("configure_empty_seats_are_ai"):
		four.configure_empty_seats_are_ai(false)
	if four.has_method("configure_seats"):
		four.configure_seats(["", "", "", ""])
	if four.has_method("start_configured_match"):
		four.start_configured_match(four.session.AiLevel.MID if four.session else 1, 0, "", [0, 1, 2, 3])
	four.configure_tournament_opponents(PackedStringArray(["國際01", "國際10"]))
	if four.has_method("_apply_seat_chrome"):
		for s in range(4):
			four._apply_seat_chrome(s)
	if four.has_method("set_tournament_hud"):
		four.set_tournament_hud(HUD)
	if four.has_method("_refresh_open_line"):
		four._refresh_open_line()
	await _wait(12)
	var names: Array = []
	for s in range(4):
		if four._seat_names.size() > s and four._seat_names[s]:
			names.append(four._seat_names[s].text)
	print("SHOT_AB_SEATS=", "|".join(names), " OPEN=", (four._open_line.text if four._open_line else ""))
	if four._tour_hud and four._open_line:
		print("SHOT_D_FOUR_Y hud_y=", four._tour_hud.global_position.y, " open_y=", four._open_line.global_position.y, " hud_h=", four._tour_hud.size.y, " open_h=", four._open_line.size.y)
	await _capture("ABD_four_seats_hud_openline.png")
	four.queue_free()
	await _wait(8)


func _shot_d_four_modes() -> void:
	# Classic
	var main_s: Script = load("res://scripts/ui/main_ui.gd")
	var main: Control = main_s.new()
	main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(main)
	await _wait(8)
	if main.has_method("configure_tournament"):
		main.configure_tournament(true)
	if main.has_method("configure_tournament_opponents"):
		main.configure_tournament_opponents(PackedStringArray(["學界01"]))
	if main.has_method("start_configured_match"):
		main.start_configured_match(1, 0)  # AiLevel, Mode.PVAI
	if main.has_method("set_tournament_hud"):
		main.set_tournament_hud(HUD)
	await _wait(10)
	await _capture("D_classic_tour_hud.png")
	main.queue_free()
	await _wait(6)

	# 立體
	var stack_s: Script = load("res://scripts/ui/stack_main_ui.gd")
	var stack: Control = stack_s.new()
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(stack)
	await _wait(10)
	if stack.has_method("configure_tournament"):
		stack.configure_tournament(true)
	if stack.has_method("configure_tournament_opponents"):
		stack.configure_tournament_opponents(PackedStringArray(["學界01"]))
	if stack.has_method("start_configured_match"):
		stack.start_configured_match(0, "", 1)
	if stack.has_method("set_tournament_hud"):
		stack.set_tournament_hud("學界賽  0勝  3／4  立體")
	await _wait(12)
	await _capture("D_stack_tour_hud.png")
	stack.queue_free()
	await _wait(6)

	# 冚
	var kam_s: Script = load("res://scripts/ui/kam_main_ui.gd")
	var kam: Control = kam_s.new()
	kam.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(kam)
	await _wait(8)
	if kam.has_method("configure_tournament"):
		kam.configure_tournament(true)
	if kam.has_method("configure_tournament_opponents"):
		kam.configure_tournament_opponents(PackedStringArray(["學界01"]))
	if kam.has_method("start_configured_match"):
		kam.start_configured_match(0)
	if kam.has_method("set_tournament_hud"):
		kam.set_tournament_hud("學界賽  0勝  4／4  冚棋")
	await _wait(10)
	await _capture("D_kam_tour_hud.png")
	kam.queue_free()
	await _wait(6)


func _shot_g_return_confirm() -> void:
	var dlg_s: Script = load("res://scripts/ui/resign_confirm_dialog.gd")
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.45, 0.72, 0.88)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(bg)
	root.add_child(host)
	var dlg: Control = dlg_s.new()
	host.add_child(dlg)
	await _wait(6)
	dlg.prompt(MangqiUx16Ui.RETURN_CONFIRM)
	await _wait(10)
	print("SHOT_G_TEXT=", dlg._label.text.replace("\n", "\\n"), " lines=", dlg._label.get_line_count(), " btn=", dlg.confirm_btn.custom_minimum_size)
	await _capture("G_return_confirm.png")
	host.queue_free()
	await _wait(6)


func _shot_f_stack_no_back() -> void:
	var home_s: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_s.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	await _wait(10)
	home.force_web_guest = true
	if home.has_method("_apply_web_ui_gates"):
		home._apply_web_ui_gates()
	if home.has_method("_open_mode_select_from_cover"):
		home._open_mode_select_from_cover()
	await _wait(4)
	if home.has_method("_on_choose_stack_mode"):
		home._on_choose_stack_mode()
	await _wait(6)
	if home.has_method("_set_stack_setup_mode"):
		home._set_stack_setup_mode(0)
	if home.has_method("_on_stack_setup_start"):
		home.selected_character_id = 0
		home._on_stack_setup_start()
	await _wait(16)
	var ui = home.get("_stack_match_ui")
	var found := 0
	if ui:
		for c in ui.get_children():
			if c is Button and str(c.text) == "回主頁":
				found += 1
	print("SHOT_F_BACK_BUTTONS=", found, " injected_meta=", (ui.has_meta("home_back_injected") if ui else "no-ui"))
	await _capture("F_stack_no_home_button.png")
	home.queue_free()
	await _wait(8)


func _shot_e_stack_error() -> void:
	var stack_s: Script = load("res://scripts/ui/stack_main_ui.gd")
	var stack: Control = stack_s.new()
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(stack)
	await _wait(10)
	if stack._board:
		stack._board.board_init_ok = false
		stack._board.board_init_error_zh = "立體棋盤載入失敗（測試）"
	if stack.has_method("_start_new"):
		stack._start_new()
	await _wait(10)
	print("SHOT_E clock=", stack._clock_running, " resign_disabled=", (stack._resign_btn.disabled if stack._resign_btn else "no"), " error=", (stack._board_error_layer.visible if stack._board_error_layer else false))
	await _capture("E_stack_init_fail_error_layer.png")
	stack.queue_free()
	await _wait(6)


func _make_flow() -> Control:
	var flow_script: Script = load("res://scripts/ui/home_flow.gd")
	var flow: Control = flow_script.new()
	flow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(flow)
	return flow


func _apply_vp(vp: Vector2i) -> void:
	var win := root as Window
	if win:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		win.content_scale_size = Vector2i(0, 0)
		win.size = vp
	root.size = vp
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(vp)
	DisplayServer.window_set_position(Vector2i(0, 0))
	await _wait(8)
	if win:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		win.content_scale_size = Vector2i(0, 0)
		win.size = vp
	DisplayServer.window_set_size(vp)
	await _wait(6)


func _capture(name: String) -> void:
	await _wait(4)
	var path := OUT.path_join(name)
	var img := root.get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("SHOT ", name, " ", img.get_width(), "x", img.get_height(), " err=", err, " bytes=", FileAccess.get_file_as_bytes(path).size())


func _wait(n: int) -> void:
	for _i in n:
		await process_frame
