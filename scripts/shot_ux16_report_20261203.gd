## xvfb screenshots for UX16 完成後回報 item 5.
## Run WITHOUT --headless, WITHOUT --quit-after, WITHOUT DISPLAY=:4.
## Pattern: env -u DISPLAY LIBGL_ALWAYS_SOFTWARE=1 xvfb-run --auto-servernum --server-args="-screen 0 1920x1080x24"
extends SceneTree

const OUT := "/workspace/mangqi-ux16-strip-notes-20261203/shots"
const VP := Vector2i(1280, 720)
const USER_CFG := "user://mangqi_tournament.cfg"

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_seed_locked_cfg()
	print("USER_CFG_ABS=", ProjectSettings.globalize_path(USER_CFG))
	await _apply_vp(VP)

	var flow: Control = _make_flow()
	await _wait(16)
	await _apply_vp(VP)

	# 1. Map locks + persistent captions
	flow.debug_show_map()
	await _wait(12)
	await _capture("01_map_locks.png")

	# 2. Click 全港 — notice stays, no 開發中
	flow.debug_press_tournament(1)
	await _wait(10)
	await _capture("02_lock_notice_quangang.png")
	flow.debug_dismiss_notice()
	await _wait(4)

	# 2b. Click 國際
	flow.debug_press_tournament(2)
	await _wait(10)
	await _capture("03_lock_notice_guoji.png")
	flow.debug_dismiss_notice()
	await _wait(4)

	# 3. Char-select banner + rule sentence (new 學界賽)
	flow.debug_press_tournament(0)
	await _wait(12)
	print("SHOT04_BANNER=", flow.debug_tour_banner_text())
	print("SHOT04_RULES=", flow.debug_tour_rules_text())
	print("SHOT04_RULES_MATCH_SOURCE=", int(flow.debug_tour_rules_text() == MangqiUx16Ui.RULES_SENTENCE))
	await _capture("04_char_banner_rules.png")

	# 4. 請先選角色 (confirm with no character)
	flow.debug_clear_chars()
	await _wait(4)
	var ev := InputEventMouseButton.new()
	ev.pressed = true
	ev.button_index = MOUSE_BUTTON_LEFT
	flow._on_confirm_dim_input(ev)
	await _wait(10)
	await _capture("05_pick_char_notice.png")
	flow.debug_dismiss_notice()
	await _wait(4)

	# 5. Continue banner 繼續：…
	var tour: MangqiTournamentProgress = flow.debug_tournament()
	tour.start_event(0, 0)
	tour.record_result(MangqiTournamentProgress.GameResult.LOSS)
	flow.debug_show_map()
	await _wait(6)
	flow.debug_press_tournament(0)
	await _wait(12)
	await _capture("06_continue_banner.png")

	# 6. Mid-card: 已勝三局 still must finish remaining
	# Reset event and record 3 wins (game 4 still remaining).
	tour.start_event(0, 0)
	for _i in 3:
		tour.record_result(MangqiTournamentProgress.GameResult.WIN)
	flow._show_mid_card(false)
	await _wait(10)
	await _capture("07_midcard_three_wins.png")
	if flow._mid_layer:
		flow._mid_layer.visible = false

	# 7. Draw mid-card writes 和
	tour.start_event(0, 0)
	tour.record_result(MangqiTournamentProgress.GameResult.DRAW)
	flow._show_mid_card(false)
	await _wait(10)
	await _capture("08_midcard_draw.png")
	if flow._mid_layer:
		flow._mid_layer.visible = false

	# 8. 決勝經典 card (2 win / 2 loss after 4 games)
	tour.start_event(0, 0)
	tour.record_result(MangqiTournamentProgress.GameResult.WIN)
	tour.record_result(MangqiTournamentProgress.GameResult.WIN)
	tour.record_result(MangqiTournamentProgress.GameResult.LOSS)
	tour.record_result(MangqiTournamentProgress.GameResult.LOSS)
	flow._show_mid_card(true)
	await _wait(10)
	await _capture("09_tiebreak_card.png")
	if flow._mid_layer:
		flow._mid_layer.visible = false

	# Keep flow for result-over-board later; hide layers.
	if flow._notice_layer:
		flow._notice_layer.visible = false

	# 9. In-match HUD bar
	var main_script: Script = load("res://scripts/ui/main_ui.gd")
	var main = main_script.new()
	main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(main)
	await _wait(12)
	if main.has_method("configure_tournament"):
		main.configure_tournament(true)
	if main.has_method("_start_new"):
		main._start_new(MangqiMatchSession.AiLevel.MID, MangqiMatchSession.Mode.PVAI)
	await _wait(12)
	var hud_tour := MangqiTournamentProgress.new()
	hud_tour.start_event(0, 0)
	if main.has_method("set_tournament_hud"):
		main.set_tournament_hud(MangqiUx16Ui.hud_bar_text(hud_tour))
	await _wait(8)
	await _capture("10_hud_bar.png")

	# 10. Resign confirm (game card, not AcceptDialog) with clock running then paused
	if main.has_method("_start_clock"):
		main._start_clock()
	if "_clock_start_msec" in main:
		var now_m: int = Time.get_ticks_msec()
		var back: int = 8000 if now_m > 8000 else maxi(now_m - 200, 1000)
		main._clock_start_msec = Time.get_ticks_msec() - back
		if main._clock_start_msec < 1:
			main._clock_start_msec = 1
		main._clock_running = true
		if main.has_method("_refresh_clock_label"):
			main._refresh_clock_label()
	if main.has_method("_on_resign"):
		main._on_resign()
	await _wait(10)
	var resign_clock := ""
	if main._clock_label:
		resign_clock = str(main._clock_label.text)
	print("RESIGN_CLOCK=", resign_clock, " running=", main._clock_running if "_clock_running" in main else "?")
	await _capture("11_resign_confirm.png")
	main.queue_free()
	await _wait(8)

	# 11. Return confirm exact text, tournament match
	var main2 = main_script.new()
	main2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(main2)
	await _wait(12)
	main2.configure_tournament(true)
	main2._start_new(MangqiMatchSession.AiLevel.MID, MangqiMatchSession.Mode.PVAI)
	await _wait(10)
	if main2.has_method("_on_options_return"):
		main2._on_options_return()
	await _wait(10)
	await _capture("12_return_confirm.png")
	main2.queue_free()
	await _wait(8)

	# 12. Four-player seats 0 and 2 你｜, opponents 電腦
	var four_script: Script = load("res://scripts/ui/four_main_ui.gd")
	var four = four_script.new()
	four.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(four)
	await _wait(12)
	if four.has_method("configure_empty_seats_are_ai"):
		four.configure_empty_seats_are_ai(false)
	if four.has_method("configure_seats"):
		four.configure_seats(["", "", "", ""])
	if four.has_method("start_configured_match"):
		four.start_configured_match(four.session.AiLevel.MID if four.session else 1, 0, "", [0, 1, 2, 3])
	await _wait(14)
	if four._seat_names.size() >= 4:
		print("FOUR_SEATS=", four._seat_names[0].text if four._seat_names[0] else "", " | ",
			four._seat_names[1].text if four._seat_names[1] else "", " | ",
			four._seat_names[2].text if four._seat_names[2] else "", " | ",
			four._seat_names[3].text if four._seat_names[3] else "")
	if four._open_line:
		print("FOUR_OPEN=", four._open_line.text)
	await _capture("13_four_seats.png")
	four.queue_free()
	await _wait(8)

	# 13. Loading overlay covering a match at 96%, bar matches label
	var main3 = main_script.new()
	main3.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(main3)
	await _wait(10)
	main3._start_new(MangqiMatchSession.AiLevel.MID, MangqiMatchSession.Mode.PVAI)
	await _wait(10)
	var overlay := MangqiMatchLoadingOverlay.new()
	root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.set_title(MangqiUx16Ui.LOADING_TITLE)
	overlay.visible = true
	overlay.set_progress(0.96)
	overlay.move_to_front()
	await _wait(8)
	print("LOADING_96 label=", overlay._label.text if overlay._label else "", " bar=", overlay._bar.value if overlay._bar else -1)
	await _capture("14_loading_96.png")
	# 立體 prep at 100%
	overlay.set_title(MangqiUx16Ui.LOADING_STACK_PREP)
	overlay.set_progress(1.0)
	await _wait(6)
	print("LOADING_STACK label=", overlay._label.text if overlay._label else "", " title=", overlay._title.text if overlay._title else "")
	await _capture("15_loading_stack_100.png")
	overlay.queue_free()
	main3.queue_free()
	await _wait(8)

	# 14. 冚 end clock not 00:00
	var kam_script: Script = load("res://scripts/ui/kam_main_ui.gd")
	var kam = kam_script.new()
	kam.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(kam)
	await _wait(14)
	if kam.has_method("_start_new"):
		kam._start_new()
	await _wait(10)
	if kam.has_method("_start_clock"):
		kam._start_clock()
	var now2: int = Time.get_ticks_msec()
	var back2: int = 125000 if now2 > 125000 else maxi(now2 - 200, 2500)
	kam._clock_start_msec = Time.get_ticks_msec() - back2
	if kam._clock_start_msec < 1:
		kam._clock_start_msec = 1
	kam._clock_running = true
	kam._clock_frozen_sec = 0
	if kam.has_method("_refresh_clock_label"):
		kam._refresh_clock_label()
	var running := str(kam._clock_label.text) if kam._clock_label else ""
	# Finish the game and show end overlay, which calls _stop_clock.
	if kam.session and kam.session.has_method("resign_human"):
		kam.session.resign_human()
	if kam.has_method("_show_end_if_needed"):
		kam._show_end_if_needed()
	await _wait(12)
	var ended := str(kam._clock_label.text) if kam._clock_label else ""
	print("KAM_END_CLOCK running_before=", running, " after_end=", ended, " frozen=", kam._clock_frozen_sec)
	await _capture("16_kam_end_clock.png")

	# 15. Opaque result card over the 冚 board (楚河漢界 should not show through)
	# Reuse flow: settle 學界 with 3 wins in 4 games, show result on top of kam.
	tour.start_event(0, 0)
	tour.record_result(MangqiTournamentProgress.GameResult.WIN)
	tour.record_result(MangqiTournamentProgress.GameResult.WIN)
	tour.record_result(MangqiTournamentProgress.GameResult.WIN)
	tour.record_result(MangqiTournamentProgress.GameResult.LOSS)
	if flow._art_layer:
		flow._art_layer.visible = false
	flow.move_to_front()
	flow._show_tournament_result()
	await _wait(12)
	print("RESULT_BODY=\n", flow.debug_result_body())
	await _capture("17_result_opaque.png")
	if flow._result_layer:
		flow._result_layer.visible = false
	kam.queue_free()
	await _wait(8)

	# 18. Tournament classic: student bust + TSV name, not 電腦
	var main_t = main_script.new()
	main_t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(main_t)
	await _wait(12)
	main_t.configure_tournament(true)
	main_t.configure_tournament_opponents(PackedStringArray(["學界01"]))
	main_t._start_new(MangqiMatchSession.AiLevel.MID, MangqiMatchSession.Mode.PVAI)
	await _wait(10)
	if main_t.has_method("set_tournament_hud"):
		var ht := MangqiTournamentProgress.new()
		ht.start_event(0, 0)
		main_t.set_tournament_hud(MangqiUx16Ui.hud_bar_text(ht))
	if main_t.has_method("_refresh"):
		main_t._refresh()
	await _wait(10)
	print("SHOT_CLASSIC_OPP name=", main_t._name_right.text if main_t._name_right else "")
	await _capture("18_tournament_classic_opponent.png")

	# 19. Continue same person: ensure twice, same id on a second classic view
	var persist := MangqiTournamentProgress.new()
	persist.start_event(0, 0)
	var first_ids: PackedStringArray = persist.ensure_opponents(1)
	var reuse_ids: PackedStringArray = persist.ensure_opponents(1)
	print("SHOT_CONTINUE_IDS first=", ",".join(first_ids), " reuse=", ",".join(reuse_ids))
	main_t.configure_tournament_opponents(reuse_ids)
	if main_t.has_method("_refresh"):
		main_t._refresh()
	await _wait(8)
	print("SHOT_CONTINUE_NAME=", main_t._name_right.text if main_t._name_right else "")
	await _capture("19_tournament_continue_same.png")
	main_t.queue_free()
	await _wait(8)

	# 20. Four-player tournament seats 1+3
	var four_t = four_script.new()
	four_t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(four_t)
	await _wait(12)
	four_t.configure_tournament(true)
	four_t.configure_tournament_opponents(PackedStringArray(["國際01", "國際10"]))
	if four_t.has_method("configure_empty_seats_are_ai"):
		four_t.configure_empty_seats_are_ai(false)
	if four_t.has_method("configure_seats"):
		four_t.configure_seats(["", "", "", ""])
	if four_t.has_method("start_configured_match"):
		four_t.start_configured_match(four_t.session.AiLevel.MID if four_t.session else 1, 0, "", [0, 1, 2, 3])
	four_t.configure_tournament_opponents(PackedStringArray(["國際01", "國際10"]))
	if four_t.has_method("_apply_seat_chrome"):
		for s in range(4):
			four_t._apply_seat_chrome(s)
	if four_t.has_method("_refresh_open_line"):
		four_t._refresh_open_line()
	await _wait(14)
	if four_t._seat_names.size() >= 4:
		print("SHOT_FOUR_OPP=", four_t._seat_names[0].text if four_t._seat_names[0] else "", " | ",
			four_t._seat_names[1].text if four_t._seat_names[1] else "", " | ",
			four_t._seat_names[2].text if four_t._seat_names[2] else "", " | ",
			four_t._seat_names[3].text if four_t._seat_names[3] else "")
	if four_t._open_line:
		print("SHOT_FOUR_OPEN=", four_t._open_line.text)
	await _capture("20_tournament_four_opponents.png")
	four_t.queue_free()

	print("SHOT_UX16_REPORT_OK")
	quit(0)


func _seed_locked_cfg() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("eligibility", "won_xuejie", false)
	cfg.set_value("eligibility", "won_quangang", false)
	cfg.set_value("eligibility", "won_guoji", false)
	cfg.set_value("active", "active", false)
	var err := cfg.save(USER_CFG)
	print("SEEDED ", USER_CFG, " err=", err, " abs=", ProjectSettings.globalize_path(USER_CFG))
	print("SEED: eligibility won_*=false, active=false (全港/國際 locked; 學界 unlocked)")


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
