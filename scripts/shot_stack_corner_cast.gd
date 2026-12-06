## Shots: 立體投能 HUD（chip／禁用／窺車）
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var out_dir := "res://Docs/screenshots"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))

	var ui_script: Script = load("res://scripts/ui/stack_main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(ui)
	await process_frame
	await process_frame

	# HUD：樂天禁用文案（可見 chip + disabled label）
	ui.configure_character(MangqiCornerCast.Id.LETIAN)
	ui.start_configured_match(MangqiStackSession.Mode.PVAI)
	await process_frame
	await get_root().get_tree().create_timer(0.4).timeout
	_shot("stack_corner_cast_letian_hud_20261109.png")

	# HUD：阿雞窺車鈕
	ui.configure_character(MangqiCornerCast.Id.AJI)
	ui.start_configured_match(MangqiStackSession.Mode.PVAI)
	await process_frame
	await get_root().get_tree().create_timer(0.35).timeout
	_shot("stack_corner_cast_aji_hud_20261109.png")

	# 阿雞發動一幀
	ui._on_skill_pressed()
	await process_frame
	await get_root().get_tree().create_timer(0.45).timeout
	_shot("stack_corner_cast_aji_peek_20261109.png")

	print("SHOT_STACK_CORNER_CAST_DONE")
	quit(0)

func _shot(name: String) -> void:
	var img: Image = get_root().get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://Docs/screenshots/%s" % name)
	img.save_png(path)
	print("SHOT_STACK_CORNER_CAST_SAVED ", path)
