## Web CJK font smoke: ensure UI font + screenshots (選角／經典設定／四人設定).
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _shot(path: String) -> void:
	await process_frame
	await process_frame
	var img: Image = get_root().get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("SHOT_CJK ", path, " err=", err)

func _run() -> void:
	MangqiArtTheme.ensure_ui_font()
	var uf: Font = MangqiArtTheme.ui_font()
	var font_ok := uf != null
	print("UI_FONT_OK=", font_ok)
	print("THEMEDB_FALLBACK=", ThemeDB.fallback_font != null)
	if not font_ok:
		print("SMOKE_WEB_CJK_FAIL missing ui font")
		quit(1)
		return

	# Glyph coverage probe (Traditional UI sample)
	var sample := "選角色經典四人冚棋難度設定開始遊戲即將推出訪客金金阿雞樂天阿隆哥"
	var missing: PackedStringArray = PackedStringArray()
	for i in sample.length():
		var ch := sample.substr(i, 1)
		# Font.get_char_size / has_char in Godot 4
		if uf.has_char(ch.unicode_at(0)) == false:
			missing.append(ch)
	print("GLYPH_MISSING_COUNT=", missing.size())
	if missing.size() > 0:
		print("GLYPH_MISSING=", "".join(missing))
		print("SMOKE_WEB_CJK_FAIL glyphs")
		quit(1)
		return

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
	for _i in 12:
		await process_frame

	home.force_web_guest = true
	home._apply_web_ui_gates()
	if home.accounts:
		home.accounts.logout()
	home._show_home()
	for _i in 6:
		await process_frame

	# Character select
	home._on_cover_solo_game()
	for _i in 4:
		await process_frame
	home._on_choose_classic_mode()
	for _i in 4:
		await process_frame
	if home._character_select_panel:
		home._character_select_panel.visible = true
		home._character_select_panel.move_to_front()
		home._refresh_character_select_ui()
	for _i in 8:
		await process_frame
	await _shot(abs_out.path_join("web_cjk_character_select.png"))

	# Classic setup
	if home._character_select_panel:
		home._character_select_panel.visible = false
	home._refresh_setup_diff_options()
	home._set_setup_mode(0)
	home._setup_panel.visible = true
	home._setup_panel.move_to_front()
	for _i in 8:
		await process_frame
	await _shot(abs_out.path_join("web_cjk_classic_setup.png"))

	# Four setup
	home._setup_panel.visible = false
	home._refresh_four_diff_options()
	home._set_four_setup_mode(0)
	if home._four_setup_panel:
		home._four_setup_panel.visible = true
		home._four_setup_panel.move_to_front()
	for _i in 8:
		await process_frame
	await _shot(abs_out.path_join("web_cjk_four_setup.png"))

	print("SMOKE_WEB_CJK_OK")
	quit(0)
