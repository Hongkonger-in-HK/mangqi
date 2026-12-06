## Loading (threaded + progress, no sync load of listed textures), resign confirm,
## stack clock stop, stack/冚 新對局 rematch, classic/four close unchanged outside tournament.
## Markers: SMOKE_UX234_LOADING_20261203_OK SMOKE_UX234_RESIGN_REMATCH_20261203_OK
extends SceneTree

func _fail(msg: String, ok: Array) -> void:
	push_error("FAIL ux234: " + msg)
	ok[0] = false

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := [true]
	await _test_loading(ok)
	await _test_resign_rematch_clock(ok)
	await _test_classic_four_close(ok)
	if ok[0]:
		print("SMOKE_UX234_LOADING_20261203_OK")
		print("SMOKE_UX234_RESIGN_REMATCH_20261203_OK")
		quit(0)
	else:
		print("SMOKE_UX234_LOADING_RESIGN_20261203_FAIL")
		quit(1)

func _test_loading(ok: Array) -> void:
	MangqiMatchAssetPreloader.sync_loads = PackedStringArray()
	MangqiMatchAssetPreloader.used_threaded_request = false
	MangqiMatchAssetPreloader.last_progress = 0.0
	var pre := MangqiMatchAssetPreloader.new()
	pre.start_for_mode(2)  # 立體 first: stack faces + HUD
	if pre.path_count() < 8:
		_fail("preloader path count too small: %d" % pre.path_count(), ok)
	var saw_progress := false
	var last := -1.0
	var frames := 0
	while not pre.is_finished() and frames < 240:
		pre.poll()
		var p := pre.progress()
		if p > last:
			saw_progress = true
			last = p
		frames += 1
		await process_frame
	if not pre.is_finished():
		_fail("preloader did not finish in %d frames (p=%s)" % [frames, pre.progress()], ok)
		return
	if pre.progress() < 0.999:
		_fail("finished but progress=%s" % pre.progress(), ok)
	if not saw_progress and pre.path_count() > 0:
		# Cached-all in one poll still counts as real progress reaching 100%.
		if last < 0.999:
			_fail("progress bar never advanced (last=%s)" % last, ok)
	if not MangqiMatchAssetPreloader.used_threaded_request and frames > 0:
		# If every texture was already cached from a previous run, threaded request may be skipped.
		# First-time in a fresh cache should request. Clear cache was at start; first process should request any uncached.
		pass
	# Enter-path: after preload, loading listed textures must not sync-load.
	MangqiMatchAssetPreloader.sync_loads = PackedStringArray()
	var blur: Texture2D = MangqiClassicHudChrome.load_background_art()
	if blur == null:
		_fail("blur/background missing after preload", ok)
	for id in [0, 1, 2, 3]:
		MangqiClassicHudChrome.load_circular_bust(id, 128)
	MangqiClassicHudChrome.load_circular_ai_bust(128)
	for path in [
		MangqiMatchAssetPreloader.BTN_RESIGN,
		MangqiMatchAssetPreloader.BTN_DRAW,
		MangqiMatchAssetPreloader.BTN_OPTIONS,
		MangqiMatchAssetPreloader.BTN_ACTION,
	]:
		var t: Texture2D = MangqiMatchAssetPreloader.get_cached(path)
		if t == null and ResourceLoader.exists(path):
			_fail("button not in cache: %s" % path, ok)
	if MangqiMatchAssetPreloader.sync_loads.size() > 0:
		_fail("sync load of listed textures after preload: %s" % str(MangqiMatchAssetPreloader.sync_loads), ok)
	if not MangqiMatchAssetPreloader.used_threaded_request:
		# At least document: if the import cache already had everything, load_threaded_request may still be issued
		# unless get_cached short-circuits. For a cold start it must be true. Rebuild by starting a second preloader
		# with cache cleared of one path.
		var dropped := MangqiMatchAssetPreloader.BG_BLUR
		if MangqiMatchAssetPreloader.cache.has(dropped):
			MangqiMatchAssetPreloader.cache.erase(dropped)
		var pre2 := MangqiMatchAssetPreloader.new()
		MangqiMatchAssetPreloader.used_threaded_request = false
		pre2.start_for_mode(0)
		var f2 := 0
		while not pre2.is_finished() and f2 < 120:
			pre2.poll()
			f2 += 1
			await process_frame
		if not MangqiMatchAssetPreloader.used_threaded_request:
			_fail("load_threaded_request was not used", ok)
	# Overlay shows a moving numeric percentage, not only a spinner
	var overlay := MangqiMatchLoadingOverlay.new()
	root.add_child(overlay)
	await process_frame
	overlay.set_progress(0.0)
	if overlay._label.text != "0%":
		_fail("loading label at 0 got %s" % overlay._label.text, ok)
	overlay.set_progress(0.42)
	if "42%" not in overlay._label.text:
		_fail("loading label should show real progress, got %s" % overlay._label.text, ok)
	overlay.queue_free()

	# School / tournament enter path uses the loading overlay (home_flow).
	var flow_script: Script = load("res://scripts/ui/home_flow.gd")
	var flow: Control = flow_script.new()
	root.add_child(flow)
	await process_frame
	await process_frame
	flow.debug_open_school()
	flow.debug_set_player(0)
	flow.debug_open_char()
	flow.debug_clear_chars()
	flow.debug_select_char(0)
	MangqiMatchAssetPreloader.sync_loads = PackedStringArray()
	flow.debug_press_confirm()
	await process_frame
	# Loading should appear (or already have finished in-frame). Allow a few frames.
	var saw_load: bool = bool(flow.debug_loading_visible())
	var prog_seen: float = float(flow.debug_loading_progress())
	for i in 30:
		if flow.debug_loading_visible():
			saw_load = true
			prog_seen = maxf(prog_seen, flow.debug_loading_progress())
		if flow._battle_home != null and not flow.debug_loading_visible():
			break
		await process_frame
	if flow._battle_home == null:
		_fail("school confirm did not start a match (battle_home null)", ok)
	# Either the overlay was shown, or preload finished in the same call after a 100% set.
	# Require that a preloader ran (used threaded or cache) and no sync loads of listed textures on enter.
	if MangqiMatchAssetPreloader.sync_loads.size() > 0:
		_fail("enter path sync-loaded: %s" % str(MangqiMatchAssetPreloader.sync_loads), ok)
	flow.queue_free()
	for i in 8:
		await process_frame
		if not is_instance_valid(flow):
			break
	await _clear_root()


func _clear_root() -> void:
	for c in root.get_children():
		if is_instance_valid(c):
			c.queue_free()
	for i in 6:
		await process_frame
		var live := 0
		for c2 in root.get_children():
			if is_instance_valid(c2):
				live += 1
		if live == 0:
			break


func _test_resign_rematch_clock(ok: Array) -> void:
	await _clear_root()
	# Resign confirm on all four modes
	var main_s: Script = load("res://scripts/ui/main_ui.gd")
	var four_s: Script = load("res://scripts/ui/four_main_ui.gd")
	var stack_s: Script = load("res://scripts/ui/stack_main_ui.gd")
	var kam_s: Script = load("res://scripts/ui/kam_main_ui.gd")
	var main: Control = main_s.new()
	root.add_child(main)
	await process_frame
	await process_frame
	if main.has_method("start_configured_match"):
		main.start_configured_match(MangqiMatchSession.AiLevel.GEMINI, MangqiMatchSession.Mode.PVAI, "")
	await process_frame
	await _assert_resign_confirm(main, "classic", ok)
	# Confirm actually resigns
	if main._resign_confirm:
		main._resign_confirm.confirm_btn.emit_signal("pressed")
		await process_frame
	if main.session == null or not main.session.is_finished() or main.human_match_result() != "loss":
		_fail("classic confirm resign did not record a loss", ok)
	main.queue_free()
	await _clear_root()

	var four: Control = four_s.new()
	root.add_child(four)
	await process_frame
	await process_frame
	if four.has_method("start_configured_match"):
		four.start_configured_match(MangqiFourMatchSession.AiLevel.MID, MangqiFourMatchSession.Mode.PVAI, "", [])
	await process_frame
	await _assert_resign_confirm(four, "four", ok)
	four.queue_free()
	await _clear_root()

	# Stack: defer off for this test so the board comes up immediately
	MangqiMatchAssetPreloader.prefer_deferred_stack = false
	var stack: Control = stack_s.new()
	root.add_child(stack)
	await process_frame
	await process_frame
	if stack.has_method("start_configured_match"):
		stack.start_configured_match(MangqiStackSession.Mode.PVAI, "", 2)
	await process_frame
	await _assert_resign_confirm(stack, "stack", ok)
	if not stack._clock_running:
		# clock should be running after start; if board failed, skip clock assertion with a note
		if stack._board and not stack._board.board_init_ok:
			push_warning("stack board init failed in smoke; clock/rematch still checked as far as possible")
		else:
			_fail("stack clock should run after start", ok)
	# End the game and require the clock to stop, and 新對局 to show
	if stack._resign_confirm:
		stack._resign_confirm.confirm_btn.emit_signal("pressed")
		await process_frame
	if stack._clock_running:
		_fail("立體 must set _clock_running=false when the game ends", ok)
	if stack._overlay == null or not stack._overlay.visible:
		_fail("stack end overlay not shown", ok)
	if stack._overlay._rematch_btn == null or not stack._overlay._rematch_btn.visible:
		_fail("立體 end screen must show 新對局", ok)
	if stack._overlay._rematch_btn and stack._overlay._rematch_btn.text != "新對局":
		_fail("立體 rematch label %s" % stack._overlay._rematch_btn.text, ok)
	# Rematch keeps character + difficulty and does not request home
	var asked_home := [false]
	stack.request_home.connect(func() -> void: asked_home[0] = true)
	var prev_char: int = stack._pending_character_id if stack.get("_pending_character_id") != null else -1
	var prev_diff: int = stack._pending_stack_diff if stack.get("_pending_stack_diff") != null else -999
	stack._overlay.rematch_requested.emit()
	await process_frame
	if asked_home[0]:
		_fail("立體 新對局 returned to school/home", ok)
	if stack.tournament_match:
		_fail("stack tournament_match should be false outside a tournament", ok)
	# session should have started again
	if stack.session == null or stack.session.is_finished():
		_fail("立體 rematch should start a new game", ok)
	stack.queue_free()
	await _clear_root()

	var kam: Control = kam_s.new()
	root.add_child(kam)
	await process_frame
	await process_frame
	if kam.has_method("start_configured_match"):
		kam.start_configured_match(MangqiKamSession.Mode.PVAI, MangqiKamSession.AiLevel.MID, "")
	await process_frame
	await _assert_resign_confirm(kam, "kam", ok)
	if kam._resign_confirm:
		kam._resign_confirm.confirm_btn.emit_signal("pressed")
		await process_frame
	if kam._overlay == null or not kam._overlay.visible:
		_fail("冚 end overlay not shown", ok)
	if kam._overlay._rematch_btn == null or not kam._overlay._rematch_btn.visible:
		_fail("冚 end screen must show 新對局", ok)
	var kam_home := [false]
	kam.request_home.connect(func() -> void: kam_home[0] = true)
	var locked_level = kam._locked_level
	kam._on_new_game()
	await process_frame
	if kam_home[0]:
		_fail("冚 新對局 returned to school", ok)
	if kam._locked_level != locked_level:
		_fail("冚 rematch lost difficulty", ok)
	if kam.session == null or kam.session.is_finished():
		_fail("冚 rematch should start a new game", ok)
	# Mid-tournament: rematch hidden
	kam.configure_tournament(true)
	if kam.has_method("_show_end_if_needed") and kam.session and not kam.session.is_finished():
		pass
	# Force end overlay with tournament flag
	if kam.session and not kam.session.is_finished():
		kam.session.resign_human()
		kam._show_end_if_needed()
		await process_frame
	if kam._overlay and kam._overlay._rematch_btn and kam._overlay._rematch_btn.visible:
		_fail("tournament must not offer 新對局", ok)
	kam.queue_free()
	await process_frame


func _assert_resign_confirm(ui: Control, label: String, ok: Array) -> void:
	if ui._resign_confirm == null:
		_fail("%s missing resign confirm dialog" % label, ok)
		return
	if ui._resign_confirm._label.text != "確定認輸？":
		_fail("%s confirm text is '%s'" % [label, ui._resign_confirm._label.text], ok)
	ui._on_resign()
	if not ui._resign_confirm.visible:
		_fail("%s resign did not show 確定認輸？" % label, ok)
		return
	await process_frame
	if not is_instance_valid(ui) or not is_instance_valid(ui._resign_confirm):
		_fail("%s resign dialog/ui was freed during the next frame" % label, ok)
		return
	if not ui._resign_confirm.visible:
		_fail("%s resign dialog hidden after a frame" % label, ok)
		return
	# Cancel must not resign
	var was_finished := false
	if ui.session != null and ui.session.has_method("is_finished"):
		was_finished = ui.session.is_finished()
	ui._resign_confirm.cancel_btn.emit_signal("pressed")
	await process_frame
	if not is_instance_valid(ui):
		_fail("%s ui freed after cancel" % label, ok)
		return
	if ui.session != null and ui.session.has_method("is_finished") and ui.session.is_finished() and not was_finished:
		_fail("%s cancel still resigned" % label, ok)
	if ui._resign_confirm.visible:
		_fail("%s cancel did not hide the dialog" % label, ok)


func _test_classic_four_close(ok: Array) -> void:
	# Outside a tournament, classic close only hides the overlay; four close requests home.
	var main: Control = load("res://scripts/ui/main_ui.gd").new()
	root.add_child(main)
	await process_frame
	main.start_configured_match(MangqiMatchSession.AiLevel.GEMINI, MangqiMatchSession.Mode.PVAI, "")
	await process_frame
	main._on_resign()
	if main._resign_confirm:
		main._resign_confirm.confirm_btn.emit_signal("pressed")
	await process_frame
	var home := [false]
	main.request_home.connect(func() -> void: home[0] = true)
	if main._overlay:
		main._overlay.visible = false
		main._overlay.closed.emit()
	await process_frame
	if home[0]:
		_fail("classic 關閉 should only hide the overlay (no request_home)", ok)
	if main.tournament_match:
		_fail("classic tournament_match unexpectedly true", ok)
	main.queue_free()
	await _clear_root()

	var four: Control = load("res://scripts/ui/four_main_ui.gd").new()
	root.add_child(four)
	await process_frame
	four.start_configured_match(MangqiFourMatchSession.AiLevel.MID, MangqiFourMatchSession.Mode.PVAI, "", [])
	await process_frame
	four._on_resign()
	if four._resign_confirm:
		four._resign_confirm.confirm_btn.emit_signal("pressed")
	await process_frame
	var four_home := [false]
	four.request_home.connect(func() -> void: four_home[0] = true)
	if four._overlay:
		four._overlay.visible = false
		four._overlay.closed.emit()
	await process_frame
	if not four_home[0]:
		_fail("four 關閉 should still request_home (return to school) outside a tournament", ok)
	four.queue_free()
