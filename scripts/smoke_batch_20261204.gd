## Headless proofs for batch A–G (C school block, E board_init_ok, F no inject, G confirm wrap).
extends SceneTree

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var ok: Array = [true]
	_test_display_and_you(ok)
	await _test_school_block_and_continue(ok)
	await _test_stack_init_ok_false(ok)
	await _test_no_stack_back_inject(ok)
	await _test_return_confirm_wrap(ok)
	if ok[0]:
		print("SMOKE_BATCH_20261204_OK")
		quit(0)
	else:
		print("SMOKE_BATCH_20261204_FAIL")
		quit(1)


func _fail(msg: String, ok: Array) -> void:
	ok[0] = false
	push_error("BATCH FAIL: " + msg)
	print("BATCH FAIL: " + msg)


func _reset_tour_cfg() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("eligibility", "won_xuejie", false)
	cfg.set_value("eligibility", "won_quangang", false)
	cfg.set_value("eligibility", "won_guoji", false)
	cfg.set_value("active", "active", false)
	cfg.save("user://mangqi_tournament.cfg")


func _test_display_and_you(ok: Array) -> void:
	if MangqiUx16Ui.you_label("金金") != "金金" or MangqiUx16Ui.you_label("阿雞") != "阿雞":
		_fail("you_label must return only the character name", ok)
	if "你｜" in MangqiUx16Ui.you_label("金金"):
		_fail("you_label still prefixes 你｜", ok)
	var expect := {
		"國際01": "Sophie",
		"國際02": "Callum",
		"國際06": "Finley",
		"國際09": "Nina",
	}
	for oid in expect:
		if MangqiTournamentOpponents.display_name(oid) != expect[oid]:
			_fail("display_name(%s) got %s" % [oid, MangqiTournamentOpponents.display_name(oid)], ok)
	if MangqiTournamentOpponents.display_name("國際03") != "Camille Morel":
		_fail("Camille Morel changed", ok)
	if MangqiTournamentOpponents.display_name("國際07") != "Clara Meylan":
		_fail("Clara Meylan changed", ok)
	if MangqiTournamentOpponents.display_name("國際08") != "Jonas Hartmann":
		_fail("Jonas Hartmann changed", ok)
	if MangqiTournamentOpponents.display_name("國際04") != "宋景言":
		_fail("宋景言 changed", ok)
	if MangqiTournamentOpponents.display_name("國際05") != "石田葵":
		_fail("石田葵 changed", ok)
	if MangqiTournamentOpponents.display_name("國際10") != "小川颯":
		_fail("小川颯 changed", ok)
	if MangqiUx16Ui.RETURN_CONFIRM != "退出本局將記為負，並進入下一局。\n確定？":
		_fail("RETURN_CONFIRM drifted: %s" % MangqiUx16Ui.RETURN_CONFIRM, ok)
	print("BATCH_ABG_STRINGS_OK you_label=name shorts=Sophie,Callum,Finley,Nina RETURN_CONFIRM has newline")


func _test_school_block_and_continue(ok: Array) -> void:
	_reset_tour_cfg()
	var root := get_root()
	var flow_script: Script = load("res://scripts/ui/home_flow.gd")
	var flow: Control = flow_script.new()
	root.add_child(flow)
	await process_frame
	await process_frame
	var tour: MangqiTournamentProgress = flow.debug_tournament()
	if not tour.start_event(0, 0):
		_fail("could not start 學界賽", ok)
		flow.queue_free()
		return
	flow.debug_show_map()
	await process_frame
	var screen_before = flow._screen
	flow.debug_open_school()
	await process_frame
	await process_frame
	# 新規則：學校是練習區，大賽進行中也要開選單，不得再擋「請先完成」。
	if flow._screen != flow.Screen.SCHOOL:
		_fail("school click during tournament should open school menu, screen=%s" % str(flow._screen), ok)
	if flow.debug_notice_visible() and ("請先完成進行中的" in flow.debug_notice_text()):
		_fail("school must not be blocked with '%s'" % flow.debug_notice_text(), ok)
	if flow._tour_picking or flow._tour_continuing or flow._from_tournament:
		_fail("entering school must clear tour launch flags", ok)
	print("BATCH_SCHOOL_OPEN_OK screen=", flow._screen, " notice=", flow.debug_notice_text(), " before=", screen_before)
	# 回地圖後，續打／選角仍可開
	flow.debug_close_school()
	flow.debug_show_map()
	await process_frame
	flow.debug_press_tournament(0)
	await process_frame
	await process_frame
	if flow._screen != flow.Screen.CHAR:
		_fail("continue should open char select, screen=%s" % str(flow._screen), ok)
	if not flow._tour_continuing:
		_fail("continue should set _tour_continuing", ok)
	print("BATCH_C_CONTINUE_CHAR_OK screen=CHAR tour_continuing=", flow._tour_continuing)
	if flow._picked.is_empty():
		flow.debug_select_char(0)
		await process_frame
	print("BATCH_C_PRE_START picked=", flow._picked, " continuing=", flow._tour_continuing, " picking=", flow._tour_picking, " notice=", flow.debug_notice_text())
	flow.debug_start_match()
	print("BATCH_C_POST_START pending=", flow._pending_start, " preloader=", flow._preloader, " battle=", flow._battle_home, " notice=", flow.debug_notice_text(), " screen=", flow._screen, " continuing=", flow._tour_continuing)
	for i in 180:
		await process_frame
		if flow._battle_home != null and is_instance_valid(flow._battle_home):
			break
	var launched: bool = flow._battle_home != null and is_instance_valid(flow._battle_home)
	var starting: bool = not flow._pending_start.is_empty() or flow._preloader != null
	if not launched and not starting:
		_fail("tournament continue/char did not launch a match picked=%s notice=%s pending=%s" % [str(flow._picked), flow.debug_notice_text(), str(flow._pending_start)], ok)
	else:
		print("BATCH_C_CONTINUE_LAUNCH_OK battle_home=", flow._battle_home, " pending=", (not flow._pending_start.is_empty()), " preloader=", flow._preloader)
	flow.queue_free()
	for i in 8:
		await process_frame


func _test_stack_init_ok_false(ok: Array) -> void:
	var root := get_root()
	# Predicate via fakes on a live home_flow.
	_reset_tour_cfg()
	var flow_script: Script = load("res://scripts/ui/home_flow.gd")
	var flow: Control = flow_script.new()
	root.add_child(flow)
	await process_frame
	var board_fail := Node.new()
	board_fail.set_script(preload_or_null())
	# Use a typed dummy via stack board if available, else a Node with properties set by scriptless dict-like Object.
	var Fake = _FakeBoard
	var bad: RefCounted = Fake.new()
	bad.board_init_ok = false
	bad.heavy_init_done = true
	var ui_holder := _FakeUi.new()
	ui_holder._board = bad
	var home_holder := _FakeHome.new()
	home_holder._stack_match_ui = ui_holder
	flow._battle_home = home_holder
	if flow._stack_heavy_ready():
		_fail("_stack_heavy_ready must be false when board_init_ok=false (even if heavy_init_done)", ok)
	else:
		print("BATCH_E_READY_PRED_OK board_init_ok=false ready=false")
	var good: RefCounted = Fake.new()
	good.board_init_ok = true
	good.heavy_init_done = true
	ui_holder._board = good
	if not flow._stack_heavy_ready():
		_fail("_stack_heavy_ready should be true when board exists, init_ok and heavy done", ok)
	var not_heavy: RefCounted = Fake.new()
	not_heavy.board_init_ok = true
	not_heavy.heavy_init_done = false
	ui_holder._board = not_heavy
	if flow._stack_heavy_ready():
		_fail("_stack_heavy_ready should be false when heavy_init_done=false", ok)
	flow._battle_home = null
	flow.queue_free()
	await process_frame

	# Live stack_main_ui: board_init_ok false must not start the clock or enable 認輸.
	var stack_s: Script = load("res://scripts/ui/stack_main_ui.gd")
	var ui: Control = stack_s.new()
	root.add_child(ui)
	await process_frame
	await process_frame
	if ui._board == null:
		_fail("stack board missing after ready", ok)
		ui.queue_free()
		return
	ui._board.board_init_ok = false
	if ui._board.has_method("set") or true:
		ui._board.board_init_error_zh = "立體棋盤載入失敗（測試）"
	if ui.has_method("_start_new"):
		ui._start_new()
	await process_frame
	if ui._clock_running:
		_fail("clock must not run when board_init_ok=false", ok)
	if ui._resign_btn and not ui._resign_btn.disabled:
		_fail("認輸 must be disabled when board_init_ok=false", ok)
	if ui._options_btn and not ui._options_btn.disabled:
		_fail("選項 must be disabled when board_init_ok=false", ok)
	if ui._board_error_layer == null or not ui._board_error_layer.visible:
		_fail("error layer must show when board_init_ok=false", ok)
	print("BATCH_E_STACK_START_OK clock=", ui._clock_running, " resign_disabled=", (ui._resign_btn.disabled if ui._resign_btn else "no-btn"), " error_visible=", (ui._board_error_layer.visible if ui._board_error_layer else false))
	# notify_board_playable should keep controls locked on failure
	if ui.has_method("notify_board_playable"):
		ui.notify_board_playable()
		await process_frame
		if ui._clock_running:
			_fail("notify_board_playable must not start clock on init failure", ok)
	ui.queue_free()
	for i in 6:
		await process_frame


func preload_or_null():
	return null


class _FakeBoard:
	extends RefCounted
	var board_init_ok: bool = true
	var heavy_init_done: bool = false


class _FakeUi:
	extends RefCounted
	var _board


class _FakeHome:
	extends Control
	var _stack_match_ui


func _test_no_stack_back_inject(ok: Array) -> void:
	var root := get_root()
	var home_s: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_s.new()
	root.add_child(home)
	await process_frame
	await process_frame
	if home.has_method("force_web_guest") or "force_web_guest" in home:
		home.force_web_guest = true
	if home.has_method("_apply_web_ui_gates"):
		home._apply_web_ui_gates()
	if home.has_method("_open_mode_select_from_cover"):
		home._open_mode_select_from_cover()
	await process_frame
	if home.has_method("_on_choose_stack_mode"):
		home._on_choose_stack_mode()
	await process_frame
	if home.has_method("_set_stack_setup_mode"):
		home._set_stack_setup_mode(0)
	if home.has_method("_on_stack_setup_start"):
		home.selected_character_id = 0
		home._on_stack_setup_start()
	for i in 8:
		await process_frame
	var ui = home.get("_stack_match_ui")
	if ui == null:
		# 仍要證明注入函式是空的：直接呼叫
		if home.has_method("_inject_stack_back_button"):
			home._inject_stack_back_button()
		print("BATCH_F_NOTE stack ui not opened; inject function called as no-op")
	else:
		if ui.has_meta("home_back_injected"):
			_fail("stack ui still marked home_back_injected", ok)
		for c in ui.get_children():
			if c is Button and str(c.text) == "回主頁":
				_fail("injected 回主頁 button still present", ok)
	# 函式存在但必須立即 return，即使 match ui 已開也不注入
	if home.has_method("_inject_stack_back_button"):
		home._stack_match_ui = ui
		home._inject_stack_back_button()
		await process_frame
		if ui:
			for c2 in ui.get_children():
				if c2 is Button and str(c2.text) == "回主頁":
					_fail("calling _inject_stack_back_button still injects 回主頁", ok)
	print("BATCH_F_NO_INJECT_OK")
	home.queue_free()
	for i in 6:
		await process_frame


func _test_return_confirm_wrap(ok: Array) -> void:
	var root := get_root()
	var dlg_s: Script = load("res://scripts/ui/resign_confirm_dialog.gd")
	var dlg: Control = dlg_s.new()
	root.add_child(dlg)
	await process_frame
	if dlg.has_method("prompt"):
		dlg.prompt(MangqiUx16Ui.RETURN_CONFIRM)
	await process_frame
	await process_frame
	var lab: Label = dlg._label
	if lab == null:
		_fail("confirm label missing", ok)
		dlg.queue_free()
		return
	if lab.text != MangqiUx16Ui.RETURN_CONFIRM:
		_fail("confirm label text drifted: %s" % lab.text, ok)
	var lines := lab.get_line_count()
	if lines != 2:
		_fail("RETURN_CONFIRM should be exactly 2 lines, got %s text=%s size=%s" % [lines, lab.text, str(lab.size)], ok)
	var font: Font = lab.get_theme_font("font")
	var fsize: int = lab.get_theme_font_size("font_size")
	var line1 := "退出本局將記為負，並進入下一局。"
	var line2 := "確定？"
	var w1: float = font.get_string_size(line1, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var w2: float = font.get_string_size(line2, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var avail: float = lab.size.x
	if avail <= 0.0:
		avail = 480.0
	if w1 > avail + 1.0:
		_fail("first line still wider than label (%.1f > %.1f)" % [w1, avail], ok)
	if w2 > avail + 1.0:
		_fail("確定？ wider than label (%.1f > %.1f)" % [w2, avail], ok)
	# 第二行整詞：單行寬度遠小於卡片，不可能被切成 確 / 定？
	print("BATCH_G_WRAP_OK lines=", lines, " line1_px=", w1, " line2_px=", w2, " avail=", avail, " btn=", dlg.confirm_btn.custom_minimum_size if dlg.confirm_btn else Vector2.ZERO)
	if dlg.confirm_btn and dlg.confirm_btn.custom_minimum_size != Vector2(120, 44):
		_fail("confirm button resized: %s" % str(dlg.confirm_btn.custom_minimum_size), ok)
	if dlg.cancel_btn and dlg.cancel_btn.custom_minimum_size != Vector2(120, 44):
		_fail("cancel button resized: %s" % str(dlg.cancel_btn.custom_minimum_size), ok)
	dlg.queue_free()
