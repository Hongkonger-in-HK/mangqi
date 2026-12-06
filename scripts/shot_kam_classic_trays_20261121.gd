## Visual evidence 2026-11-21: 冚棋經典左右吃子托盤，無戰報。
## Native window shots at 1280×800, 1600×900, 1280×720. Not web letterbox.
extends SceneTree

const OUT_REL := "res://Docs/screenshots/kam_classic_trays_20261121"

func _init() -> void:
	call_deferred("_run")

func _wait(n: int = 6) -> void:
	for _i in n:
		await process_frame

func _resize(vp: Vector2i) -> void:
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

func _clear() -> void:
	for c in root.get_children():
		c.queue_free()
	await _wait(4)

func _save(name: String) -> void:
	await _wait(12)
	var abs_out := ProjectSettings.globalize_path(OUT_REL)
	DirAccess.make_dir_recursive_absolute(abs_out)
	var path := abs_out.path_join(name)
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", name, " ", img.get_width(), "x", img.get_height())

func _tag(vp: Vector2i) -> String:
	return "%dx%d" % [vp.x, vp.y]

func _run() -> void:
	MangqiArtTheme.ensure_ui_font()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REL))
	for vp in [Vector2i(1600, 900), Vector2i(1280, 800), Vector2i(1280, 720)]:
		_resize(vp)
		await _opening(vp)
		await _capture(vp, true)
		await _capture(vp, false)
	print("SHOT_KAM_CLASSIC_TRAYS_20261121_OK")
	quit(0)

func _kam_ui_from_school(char_id: int, vp: Vector2i) -> Control:
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home.size = Vector2(vp)
	root.add_child(home)
	home.start_school_flow_match(3, false, 1, char_id, -1)
	await _wait(14)
	var ui = home._kam_match_ui
	if ui == null:
		push_error("SHOT_FAIL no 冚棋 HUD")
		return null
	if ui._ai_timer:
		ui._ai_timer.stop()
	_resize(vp)
	if home:
		home.size = Vector2(vp)
	if ui:
		ui.size = Vector2(vp)
		if ui.has_method("_apply_classic_hud_metrics"):
			ui._apply_classic_hud_metrics()
	await _wait(8)
	return ui

func _opening(vp: Vector2i) -> void:
	await _clear()
	var ui: Control = await _kam_ui_from_school(MangqiCornerCast.Id.AJI, vp)
	if ui == null:
		return
	if ui._ai_timer:
		ui._ai_timer.stop()
	await _save("01_school_solo_opening_%s.png" % _tag(vp))

func _capture(vp: Vector2i, revealed: bool) -> void:
	await _clear()
	var ui: Control = await _kam_ui_from_school(MangqiCornerCast.Id.AJI, vp)
	if ui == null:
		return
	if ui._ai_timer:
		ui._ai_timer.stop()
	var typ: int = MangqiKamPiece.Type.HORSE if revealed else MangqiKamPiece.Type.CANNON
	_prepare_file_capture(ui, typ, revealed)
	var mv := MangqiKamMove.new(0, 7, 0, 3)
	if ui.session != null and ui.session.rules != null and ui.session.rules.is_legal(mv):
		ui._try_move(mv)
	if ui._ai_timer:
		ui._ai_timer.stop()
	await _wait(10)
	var name := "02_revealed_capture_%s.png" if revealed else "03_blind_capture_%s.png"
	await _save(name % _tag(vp))

func _prepare_file_capture(ui: Control, victim_type: int, victim_revealed: bool) -> void:
	var rules: MangqiKamRules = ui.session.rules
	rules.board.clear()
	rules.public_captures.clear()
	rules.private_loss_log = {
		MangqiKamPiece.ColorSide.RED: [],
		MangqiKamPiece.ColorSide.BLACK: [],
	}
	rules.last_message = ""
	rules.check_warning = ""
	rules.chase_warning = ""
	rules.no_capture_plies = 0
	rules.plies_played = 0
	rules.outcome = MangqiWinCondition.Outcome.NONE
	rules.side_to_move = MangqiKamPiece.ColorSide.RED
	var rk := MangqiKamPiece.new(MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true)
	var bk := MangqiKamPiece.new(MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true)
	rules.board.set_piece(4, 9, rk)
	rules.board.set_piece(4, 0, bk)
	var mid := MangqiKamPiece.new(MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.RED, true)
	rules.board.set_piece(4, 5, mid)
	var ju := MangqiKamPiece.new(MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true)
	rules.board.set_piece(0, 7, ju)
	var vic := MangqiKamPiece.new(victim_type, MangqiKamPiece.ColorSide.BLACK, victim_revealed)
	vic.start_x = 0
	vic.start_y = 3
	rules.board.set_piece(0, 3, vic)
	ui._board.set_board(rules.board)
	ui._clear_selection()
	ui._refresh_hud()
