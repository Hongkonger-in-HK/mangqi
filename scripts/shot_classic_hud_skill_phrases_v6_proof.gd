## Unofficial proof: all four locked skill phrases in the v6 shells. Does not overwrite official or v5 shots.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)
	var vp := Vector2i(1600, 900)
	_resize_window(vp)
	# 樂天 強運 / 阿隆哥 回棋（每局 1） — the two phrases not in the official 阿雞／金金 shots.
	await _shot_pair(abs_out, vp, MangqiCornerCast.Id.LETIAN, MangqiCornerCast.Id.LONGGE, "classic_hud_gemini4_skill_phrases_letian_longge_v6_proof_20261110.png")
	# 回棋 on the left / 強運 on the right — both shells with the long phrase and a short one.
	await _shot_pair(abs_out, vp, MangqiCornerCast.Id.LONGGE, MangqiCornerCast.Id.LETIAN, "classic_hud_gemini4_skill_phrases_longge_letian_v6_proof_20261110.png")
	# Swap of the official pair so 棋力／窺車 also each appear on both shell colours.
	await _shot_pair(abs_out, vp, MangqiCornerCast.Id.JINJIN, MangqiCornerCast.Id.AJI, "classic_hud_gemini4_skill_phrases_jinjin_aji_v6_proof_20261110.png")
	print("SHOT_CLASSIC_HUD_SKILL_PHRASES_V6_PROOF_OK")
	quit(0)

func _resize_window(vp: Vector2i) -> void:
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

func _clear_root() -> void:
	for c in root.get_children():
		c.queue_free()
	for _i in 4:
		await process_frame

func _shot_pair(abs_out: String, vp: Vector2i, left_id: int, right_id: int, fname: String) -> void:
	await _clear_root()
	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size = Vector2(vp)
	root.add_child(ui)
	for _i in 12:
		await process_frame
	ui.player_b_username = "對手"
	ui.configure_character(left_id, right_id)
	ui._start_new(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVP)
	for _j in 8:
		await process_frame
	ui._clock_start_msec = Time.get_ticks_msec() - 83000
	ui._clock_running = true
	ui._refresh_clock_label()
	ui._status.text = ""
	ui._hide_warn_banner()
	ui._close_options()
	for _k in 16:
		await process_frame
	var path := abs_out.path_join(fname)
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT_PROOF ", fname, " left=", ui._skill_btn_left.text, " right=", ui._skill_btn_right.text, " names=", ui._name_left.text, "/", ui._name_right.text)
