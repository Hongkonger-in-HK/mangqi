## Windowed shots: in-match toolbars have no opponent / difficulty menus.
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
	for _i in 8:
		await process_frame
	var ok: bool = home.accounts.login("shotcheck", "shotcheck")
	if not ok:
		ok = home.accounts.register("shotcheck", "shotcheck")
	if not ok:
		print("SHOT_FAIL_LOGIN")
		quit(1)
		return
	home._refresh_auth_ui()
	home._on_start()
	for _j in 4:
		await process_frame
	if not home._mode_select_panel.visible:
		print("SHOT_FAIL_MODE")
		quit(1)
		return
	home._on_choose_classic_mode()
	for _k in 3:
		await process_frame
	# Character page is before setup. Advance with the existing next step.
	home._character_select_panel.visible = false
	home._refresh_setup_diff_options()
	home._set_setup_mode(home._setup_match_mode)
	home._setup_panel.visible = true
	home._setup_panel.move_to_front()
	for _s in 3:
		await process_frame
	var diff0 := str(home._setup_diff.get_item_text(0))
	print("CLASSIC_SETUP mode=", home._setup_match_mode, " diff0=", diff0, " items=", home._setup_diff.item_count)
	home._on_setup_start()
	for _n in 12:
		await process_frame
	if home._match_ui == null or not home._match_ui.visible:
		print("SHOT_FAIL_CLASSIC")
		quit(1)
		return
	var ui: Control = home._match_ui
	if ui._ai_timer:
		ui._ai_timer.stop()
	var bad := _scan_forbidden(ui)
	var buttons := _button_texts(ui)
	print("CLASSIC_BUTTONS ", buttons)
	print("CLASSIC_BAD ", bad)
	print("CLASSIC_TURN ", ui._turn.text, " STATUS ", ui._status.text, " started=", ui.session.has_started)
	if bad != "" or not ui.session.has_started:
		print("SHOT_FAIL_CLASSIC_UI")
		quit(1)
		return
	var classic_path := abs_out.path_join("classic_in_match_no_menus.png")
	var img := await _grab()
	var err := img.save_png(classic_path)
	print("SAVED_CLASSIC ", classic_path, " err=", err)

	# New game reuses locked mode/level and still shows no menus.
	var before_mode = ui.session.mode
	var before_level = ui.session.ai_level
	ui._on_new_game()
	for _r in 4:
		await process_frame
	if ui._ai_timer:
		ui._ai_timer.stop()
	bad = _scan_forbidden(ui)
	print("CLASSIC_REMATCH mode=", ui.session.mode, " level=", ui.session.ai_level, " bad=", bad, " pvp_dialog=", ui._pvp_login_dialog.visible)
	if bad != "" or ui.session.mode != before_mode or ui.session.ai_level != before_level or ui._pvp_login_dialog.visible:
		print("SHOT_FAIL_CLASSIC_REMATCH")
		quit(1)
		return

	home._show_home()
	for _h in 3:
		await process_frame
	home._on_start()
	for _m in 3:
		await process_frame
	home._on_choose_four_mode()
	for _f in 3:
		await process_frame
	home._set_four_setup_mode(0)
	var fdiff := str(home._four_setup_diff.get_item_text(home._four_setup_diff.selected))
	print("FOUR_SETUP mode=", home._four_setup_match_mode, " diff=", fdiff)
	home._on_four_setup_start()
	for _g in 12:
		await process_frame
	if home._four_match_ui == null or not home._four_match_ui.visible:
		print("SHOT_FAIL_FOUR")
		quit(1)
		return
	var fui: Control = home._four_match_ui
	if fui._ai_timer:
		fui._ai_timer.stop()
	bad = _scan_forbidden(fui)
	buttons = _button_texts(fui)
	print("FOUR_BUTTONS ", buttons)
	print("FOUR_BAD ", bad)
	print("FOUR_TURN ", fui._turn.text, " STATUS ", fui._status.text, " started=", fui.session.has_started)
	if bad != "" or not fui.session.has_started:
		print("SHOT_FAIL_FOUR_UI")
		quit(1)
		return
	var four_path := abs_out.path_join("four_in_match_no_menus.png")
	img = await _grab()
	err = img.save_png(four_path)
	print("SAVED_FOUR ", four_path, " err=", err)

	before_mode = fui.session.mode
	before_level = fui.session.ai_level
	fui._on_new_game()
	for _q in 4:
		await process_frame
	if fui._ai_timer:
		fui._ai_timer.stop()
	bad = _scan_forbidden(fui)
	print("FOUR_REMATCH mode=", fui.session.mode, " level=", fui.session.ai_level, " bad=", bad, " pvp_dialog=", fui._pvp_login_dialog.visible)
	if bad != "" or fui.session.mode != before_mode or fui.session.ai_level != before_level or fui._pvp_login_dialog.visible:
		print("SHOT_FAIL_FOUR_REMATCH")
		quit(1)
		return
	print("SHOT_NO_MENUS_OK")
	quit(0)

func _scan_forbidden(node: Node) -> String:
	var hits: PackedStringArray = PackedStringArray()
	_walk(node, hits)
	return ",".join(hits)

func _walk(node: Node, hits: PackedStringArray) -> void:
	if node is OptionButton:
		hits.append("OptionButton:" + str(node.name))
	if node is Control and (node as Control).is_visible_in_tree():
		var txt := ""
		if node is Button:
			txt = (node as Button).text
		elif node is OptionButton:
			txt = (node as OptionButton).text
		elif node is Label:
			txt = (node as Label).text
		for word in ["PvAI", "PvP", "本地雙人", "玩家 vs AI", "玩家 vs 玩家", "難度"]:
			if word != "" and word in txt:
				hits.append(word + "@" + txt)
		# Difficulty menu labels only when they are the whole control text (not buried in status).
		if txt in ["低", "Grok", "高", "隱藏"]:
			hits.append("diff@" + txt)
	for c in node.get_children():
		_walk(c, hits)

func _button_texts(node: Node) -> String:
	var parts: PackedStringArray = PackedStringArray()
	_buttons(node, parts)
	return "|".join(parts)

func _buttons(node: Node, parts: PackedStringArray) -> void:
	if node is Button and (node as Control).is_visible_in_tree():
		var t := str((node as Button).text)
		if t != "":
			parts.append(t)
	for c in node.get_children():
		_buttons(c, parts)

func _grab() -> Image:
	for _i in 4:
		await process_frame
	var tex: ViewportTexture = get_root().get_viewport().get_texture()
	if tex == null:
		print("SHOT_FAIL_TEXTURE")
		quit(1)
		return null
	return tex.get_image()
