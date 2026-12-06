## Screenshots: sai challenge dialog, in-match sai name, win/loss copy.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 800))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	# Ensure shotcheck has rating 1500 and fresh 1500 threshold
	var svc := MangqiAccountService.new()
	if not svc.login("shotcheck", "shotcheck"):
		push_error("SHOT_SAI: cannot login shotcheck")
		quit(1)
		return
	svc.update_current_player_rating(1500)
	# Clear triggered/deferred for reproducible dialog
	var rec_any = svc._find_record("shotcheck")
	if typeof(rec_any) == TYPE_DICTIONARY:
		var rec: Dictionary = rec_any
		rec["sai_triggered"] = []
		rec["sai_deferred"] = -1
		svc._persist()
		svc.current_player = svc._to_profile(rec)
	svc.logout()

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(home)
	for _i in 10:
		await process_frame

	# Login shotcheck
	home._mode = home.AuthMode.LOGIN
	home._set_mode(home.AuthMode.LOGIN)
	home._user_edit.text = "shotcheck"
	home._pass_edit.text = "shotcheck"
	home._on_confirm()
	for _i in 20:
		await process_frame

	# Force offer if deferred call missed timing
	if home._sai_challenge_panel == null or not home._sai_challenge_panel.visible:
		home._maybe_offer_sai_challenge()
	for _i in 8:
		await process_frame

	var challenge_path := abs_out.path_join("sai_challenge.png")
	get_root().get_viewport().get_texture().get_image().save_png(challenge_path)
	print("SHOT_SAI_CHALLENGE ", challenge_path)

	# Accept challenge
	home._pending_sai_threshold = 1500
	home._start_sai_challenge(1500)
	for _i in 20:
		await process_frame

	var match_path := abs_out.path_join("sai_in_match.png")
	get_root().get_viewport().get_texture().get_image().save_png(match_path)
	print("SHOT_SAI_MATCH ", match_path)

	# Force win overlay copy
	if home._match_ui != null and home._match_ui.session != null:
		var session = home._match_ui.session
		session.human_color = MangqiPiece.ColorSide.RED
		session.ai_color = MangqiPiece.ColorSide.BLACK
		session.rules.colors_assigned = true
		session.rules.resign(MangqiPiece.ColorSide.BLACK)
		session._settle_elo_if_needed()
		home._match_ui._on_game_ended()
	for _i in 12:
		await process_frame
	var win_path := abs_out.path_join("sai_win_nod.png")
	get_root().get_viewport().get_texture().get_image().save_png(win_path)
	print("SHOT_SAI_WIN ", win_path)

	# Loss copy
	if home._match_ui != null:
		home._match_ui._start_new(MangqiMatchSession.AiLevel.SAI, MangqiMatchSession.Mode.PVAI)
		var s2 = home._match_ui.session
		s2.human_color = MangqiPiece.ColorSide.RED
		s2.ai_color = MangqiPiece.ColorSide.BLACK
		s2.rules.colors_assigned = true
		s2.resign_human()
		home._match_ui._on_game_ended()
	for _i in 12:
		await process_frame
	var loss_path := abs_out.path_join("sai_loss_take.png")
	get_root().get_viewport().get_texture().get_image().save_png(loss_path)
	print("SHOT_SAI_LOSS ", loss_path)

	# Login screen must not mention sai — capture home logged-out
	home._on_logout()
	if home._sai_challenge_panel:
		home._sai_challenge_panel.visible = false
	home._show_home()
	for _i in 8:
		await process_frame
	var login_path := abs_out.path_join("sai_login_no_mention.png")
	get_root().get_viewport().get_texture().get_image().save_png(login_path)
	print("SHOT_SAI_LOGIN ", login_path)

	print("SHOT_SAI_DONE")
	quit(0)
