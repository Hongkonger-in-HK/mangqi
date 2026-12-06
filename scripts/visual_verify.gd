## Visual self-check: board + overlays + PvP winner login name; saves PNGs then quits.
extends SceneTree

const OUT_DIR := "res://Docs/screenshots"

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var abs_out := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_out)

	# Accounts still used for PvP overlay name check. 2026-11-14: 勝負不再計分，
	# 不再要求 settle／寫回積分。
	var acc_path := ProjectSettings.globalize_path("res://Data/accounts_visual.json")
	if FileAccess.file_exists(acc_path):
		DirAccess.remove_absolute(acc_path)
	var svc := MangqiAccountService.new(acc_path)
	svc.register("ShotPlayer", "pw")
	svc.logout()
	svc.register("RivalPlayer", "pw2")
	svc.logout()
	svc.login("ShotPlayer", "pw")
	var before := int(svc.current_player["rating"])
	var session := MangqiMatchSession.new()
	session.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	session.configure_ratings(before)
	session.human_color = MangqiPiece.ColorSide.RED
	session.ai_color = MangqiPiece.ColorSide.BLACK
	session.rules.colors_assigned = true
	session.rules.first_mover_color = MangqiPiece.ColorSide.RED
	session.rules.resign(MangqiPiece.ColorSide.BLACK)
	session._settle_elo_if_needed()
	print("VISUAL_ELO before=%d settled=%s (scoring disabled)" % [before, str(session.elo_settled())])

	DisplayServer.window_set_size(Vector2i(960, 640))
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(ui)
	get_root().add_child(root)
	await process_frame
	await process_frame
	await process_frame
	ui.configure_accounts(svc, "RivalPlayer")

	ui._start_new(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	var board: MangqiBoard = ui.session.rules.board
	var revealed := 0
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and revealed < 10:
				p.is_revealed = true
				revealed += 1
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.colors_assigned = true
	ui._selected = Vector2i(0, 0)
	ui._refresh()
	for _i in 8:
		await process_frame
	await _shot(root, abs_out.path_join("a_board_wood_discs.png"))

	ui._overlay.show_result(MangqiEndOverlay.Kind.WIN, "你贏了！", "")
	await process_frame
	await process_frame
	await _shot(root, abs_out.path_join("b_win_overlay.png"))

	ui._overlay.show_result(MangqiEndOverlay.Kind.LOSS, "你輸了！", "")
	await process_frame
	await process_frame
	await _shot(root, abs_out.path_join("b2_loss_overlay.png"))

	# --- PvP: real dual accounts → overlay must show login name (RivalPlayer) ---
	ui.player_b_username = "RivalPlayer"
	ui._start_new(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVP)
	# Force red (ShotPlayer) resign → RivalPlayer wins
	ui.session.rules.colors_assigned = true
	ui.session.rules.first_mover_color = MangqiPiece.ColorSide.RED
	ui.session.rules.side_to_move = MangqiPiece.ColorSide.RED
	ui.session.resign_human()
	ui._on_game_ended()
	await process_frame
	await process_frame
	await process_frame
	var title_text: String = ui._overlay._title.text
	print("VISUAL_PVP_TITLE=", title_text)
	if title_text.find("RivalPlayer") < 0:
		push_error("VISUAL_PVP_NAME_FAIL expected RivalPlayer in '%s'" % title_text)
		quit(1)
		return
	if title_text.find("對手") >= 0:
		push_error("VISUAL_PVP_PLACEHOLDER_FAIL")
		quit(1)
		return
	await _shot(root, abs_out.path_join("b3_pvp_overlay.png"))
	await _shot(root, abs_out.path_join("b4_pvp_winner_login_name.png"))

	# 2026-11-14: 勝負不再改分；保留截圖路徑，不再斷言積分增減。
	svc.logout()
	svc.login("ShotPlayer", "pw")
	var a_r := int(svc.current_player["rating"])
	svc.logout()
	svc.login("RivalPlayer", "pw2")
	var b_r := int(svc.current_player["rating"])
	print("VISUAL_PVP_RATING_UNCHANGED ShotPlayer=%d RivalPlayer=%d" % [a_r, b_r])

	ui._overlay.visible = false
	ui._update_rating_chip()
	await process_frame
	await _shot(root, abs_out.path_join("c_score_after_win.png"))

	print("VISUAL_OK out=", abs_out)
	quit(0)

func _shot(node: CanvasItem, path: String) -> void:
	await process_frame
	var img: Image = get_root().get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path)
