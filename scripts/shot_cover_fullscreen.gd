## Capture four protagonist covers fullscreen + settings switch; print stretch + hotspot rects.
extends SceneTree

const OUT_NAMES := {
	MangqiCornerCast.Id.JINJIN: "cover_fs_jinjin.png",
	MangqiCornerCast.Id.AJI: "cover_fs_aji.png",
	MangqiCornerCast.Id.LETIAN: "cover_fs_letian.png",
	MangqiCornerCast.Id.LONGGE: "cover_fs_along.png",
}

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 800))
	get_root().size = Vector2i(1280, 800)
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var cfg := ConfigFile.new()
	cfg.set_value("cover", "protagonist_id", MangqiCornerCast.Id.JINJIN)
	cfg.save("user://mangqi_ui.cfg")

	var ps: PackedScene = load("res://scenes/main.tscn")
	var home: Node = ps.instantiate()
	get_root().add_child(home)
	for _i in 50:
		await process_frame

	if home.get("_bg_tex") == null or home._bg_tex.texture == null:
		push_error("COVER_BG_MISSING")
		quit(1)
		return

	var stretch := int(home._bg_tex.stretch_mode)
	print("COVER_STRETCH_MODE=", stretch, " STRETCH_SCALE=", TextureRect.STRETCH_SCALE)
	print("COVER_ART=", home.COVER_ART_W, "x", home.COVER_ART_H)
	print("COVER_HOTSPOTS=", home.COVER_HOTSPOTS)
	var tex_sz: Vector2 = home._bg_tex.texture.get_size()
	print("COVER_TEX_SIZE=", tex_sz)
	var vp: Vector2 = get_root().get_viewport().get_visible_rect().size
	print("COVER_VIEWPORT=", vp)

	# Hotspot global rects for verification
	if home._cover_menu:
		for c in home._cover_menu.get_children():
			var r: Rect2 = c.get_global_rect()
			print("HOTSPOT ", c.name, " rect=", r)

	# Four covers
	for cid in [MangqiCornerCast.Id.JINJIN, MangqiCornerCast.Id.AJI, MangqiCornerCast.Id.LETIAN, MangqiCornerCast.Id.LONGGE]:
		home._apply_cover_protagonist(cid, true)
		home._show_home()
		for _i in 20:
			await process_frame
		var fname: String = str(OUT_NAMES[cid])
		_shot(abs_out, fname)
		print("SHOT ", fname, " id=", cid, " stretch=", home._bg_tex.stretch_mode)

	# Settings with protagonist button
	home._on_open_settings()
	for _i in 16:
		await process_frame
	_shot(abs_out, "cover_fs_settings_switch.png")
	print("SHOT cover_fs_settings_switch.png settings_vis=", home._settings_panel.visible if home._settings_panel else false)

	# Optional: open picker then apply along and show cover again
	home._on_open_protagonist_picker()
	for _i in 16:
		await process_frame
	_shot(abs_out, "cover_fs_protagonist_picker.png")
	print("SHOT cover_fs_protagonist_picker.png")

	home._on_pick_cover_protagonist(MangqiCornerCast.Id.LONGGE)
	for _i in 12:
		await process_frame
	home._show_home()
	for _i in 16:
		await process_frame
	_shot(abs_out, "cover_fs_after_switch_along.png")
	print("SHOT cover_fs_after_switch_along.png")

	print("SHOT_COVER_FULLSCREEN_OK")
	quit(0)

func _shot(dir: String, name: String) -> void:
	var img: Image = get_root().get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(name))
