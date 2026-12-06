## Shots: 冚棋設定 hint＋對局 HUD「本模式不可用投能。」
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var out_dir := "res://Docs/screenshots"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(home)
	await process_frame
	await process_frame

	var acc: MangqiAccountService = home.accounts
	if not acc.user_exists("kamnocast"):
		acc.register("kamnocast", "kamnocast1")
	else:
		acc.login("kamnocast", "kamnocast1")
	home._refresh_auth_ui()
	if home.has_method("_show_home"):
		home._show_home()
	home._on_choose_kam_mode()
	await process_frame
	await get_root().get_tree().create_timer(0.35).timeout
	_shot("kam_no_cast_setup_20261109.png")

	home._open_kam_match(MangqiKamSession.Mode.PVAI, MangqiKamSession.AiLevel.EASY, "")
	await process_frame
	await get_root().get_tree().create_timer(0.5).timeout
	_shot("kam_no_cast_hud_20261109.png")

	print("SHOT_KAM_NO_CAST_UI_DONE")
	quit(0)

func _shot(name: String) -> void:
	var img: Image = get_root().get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://Docs/screenshots/%s" % name)
	img.save_png(path)
	print("SHOT_KAM_NO_CAST_SAVED ", path)
