## Screenshot: mode select has no「棋王模式」.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SHOT_NO_KING_BEGIN")
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 8:
		await process_frame

	var ok: bool = home.accounts.login("shotcheck", "shotcheck")
	if not ok:
		ok = home.accounts.register("shotcheck", "shotcheck")
	if not ok:
		ok = home.accounts.register("nokingshot", "nokingshot")
		if ok:
			home.accounts.login("nokingshot", "nokingshot")
	if not home.accounts.is_logged_in():
		push_error("login failed")
		print("SHOT_NO_KING_FAIL_LOGIN")
		quit(1)
		return

	home._refresh_auth_ui()
	home._on_start()
	for _i in 12:
		await process_frame
	if home._mode_select_panel == null or not home._mode_select_panel.visible:
		push_error("mode select not visible")
		print("SHOT_NO_KING_FAIL_MODE")
		quit(1)
		return
	home._mode_select_panel.move_to_front()
	for _i in 6:
		await process_frame

	if _has_king_label(home._mode_select_panel):
		push_error("棋王 still present on mode select")
		print("SHOT_NO_KING_FAIL_TEXT")
		quit(1)
		return

	var select_path := abs_out.path_join("no_king_mode_select.png")
	var tex = root.get_viewport().get_texture()
	if tex == null:
		push_error("viewport texture null")
		print("SHOT_NO_KING_FAIL_TEX")
		quit(1)
		return
	var img = tex.get_image()
	if img == null:
		push_error("image null")
		print("SHOT_NO_KING_FAIL_IMG")
		quit(1)
		return
	img.save_png(select_path)
	print("SHOT_NO_KING_SELECT ", select_path)
	print("SHOT_NO_KING_OK")
	quit(0)


func _has_king_label(node: Node) -> bool:
	if node is Label:
		if "棋王" in (node as Label).text:
			return true
	if node is Button:
		if "棋王" in (node as Button).text:
			return true
	for c in node.get_children():
		if _has_king_label(c):
			return true
	return false
