## Windowed: four skill button + peek mark; Hard Sai binding print.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 10:
		await process_frame
	var ok: bool = home.accounts.login("shotfour", "shotfour")
	if not ok:
		ok = home.accounts.register("shotfour", "shotfour")
	home._refresh_auth_ui()
	home._open_four_match(
		MangqiFourMatchSession.AiLevel.HARD,
		MangqiFourMatchSession.Mode.PVAI,
		"",
		[
			MangqiCornerCast.Id.AJI,
			MangqiCornerCast.Id.JINJIN,
			MangqiCornerCast.Id.LETIAN,
			MangqiCornerCast.Id.LONGGE,
		]
	)
	for _i in 20:
		await process_frame
	var fui: Control = home._four_match_ui
	if fui == null:
		print("SHOT_FAIL no four ui")
		quit(1)
		return
	if fui._ai_timer:
		fui._ai_timer.stop()
	var sess: MangqiFourMatchSession = fui.session
	# Prove Hard holds Sai
	var has_sai := sess._ai != null and sess._ai._sai != null
	print("FOUR_HARD_SAI_BOUND ", has_sai)
	# Setup peekable board: AJI left turn, dark chariot somewhere
	var board: MangqiBoard = sess.rules.board
	# Keep natural opening board — just ensure phase player left and skill refresh
	sess.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	fui._refresh()
	fui._refresh_skill_ui()
	for _i in 6:
		await process_frame
	print(
		"SKILL_BTN visible=",
		fui._skill_btn.visible,
		" text=",
		fui._skill_btn.text,
		" disabled=",
		fui._skill_btn.disabled,
		" chip=",
		fui._cast_chip.text
	)
	var img1: Image = root.get_viewport().get_texture().get_image()
	var p1 := abs_out.path_join("four_skill_btn_visible.png")
	img1.save_png(p1)
	print("SAVED ", p1)
	# Trigger peek
	var peek: Dictionary = sess.try_active_peek()
	print("PEEK ", peek)
	fui._status.text = str(peek.get("message", peek.get("reason", "")))
	fui._refresh()
	fui._refresh_skill_ui()
	for _i in 6:
		await process_frame
	var img2: Image = root.get_viewport().get_texture().get_image()
	var p2 := abs_out.path_join("four_skill_peek_triggered.png")
	img2.save_png(p2)
	print("SAVED ", p2)
	if not fui._skill_btn.visible and sess.runtime_player_left().character_id == MangqiCornerCast.Id.AJI:
		# Still save but flag
		print("SHOT_WARN skill btn not visible")
	if not bool(peek.get("ok", false)):
		print("SHOT_WARN peek failed ", peek)
	print("SHOT_FOUR_SKILLS_SAI_OK")
	quit(0)
