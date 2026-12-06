## 經典 HUD 托盤置中 _v7 截圖與程式量測（新目錄，不覆寫 v6）。
## 視窗：1280×800 必備；16:9（1600×900）一併附上。
extends SceneTree

const OUT_DIR := "res://Docs/screenshots/classic_hud_tray_v7_20261114"
const MARGIN_TOL := 1.0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var abs_out := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_out)
	var failed := false
	for vp in [Vector2i(1280, 800), Vector2i(1600, 900)]:
		if not await _shot_at(abs_out, vp):
			failed = true
	if failed:
		print("SHOT_CLASSIC_HUD_TRAY_V7_FAIL")
		quit(1)
		return
	print("SHOT_CLASSIC_HUD_TRAY_V7_OK")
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


func _freeze_clock(ui: Control, sec: int) -> void:
	ui._clock_running = false
	ui._clock_frozen_sec = sec
	if ui._clock_timer:
		ui._clock_timer.stop()
	ui._refresh_clock_label()


func _fill_trays(ui: Control) -> void:
	# 左右托盤都有子：黑 11、紅 7，其餘翻開以免整盤都是暗棋背面。
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.colors_assigned = true
	ui.session.rules.first_mover_color = MangqiPiece.ColorSide.RED
	ui.session.rules.side_to_move = MangqiPiece.ColorSide.RED
	var board: MangqiBoard = ui.session.rules.board
	var removed_black := 0
	var removed_red := 0
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null:
				continue
			if int(p.color) == int(MangqiPiece.ColorSide.BLACK) and removed_black < 11:
				board.set_piece(x, y, null)
				removed_black += 1
			elif int(p.color) == int(MangqiPiece.ColorSide.RED) and removed_red < 7:
				board.set_piece(x, y, null)
				removed_red += 1
	for y2 in MangqiBoard.HEIGHT:
		for x2 in MangqiBoard.WIDTH:
			var p2: MangqiPiece = board.get_piece(x2, y2)
			if p2 != null:
				p2.is_revealed = true
	ui._selected = Vector2i(-1, -1)
	ui._sync_classic_trays()
	ui._refresh_seat_chrome()
	ui._refresh()


func _rects_overlap(a: Rect2, b: Rect2, pad: float = 1.0) -> bool:
	return a.grow(-pad).intersects(b.grow(-pad))


func _print_margins(tag: String, side: String, tray: Control) -> bool:
	var m: Dictionary = tray.grid_margins_in_card()
	var left := float(m["left"])
	var right := float(m["right"])
	var top := float(m["top"])
	var bottom := float(m["bottom"])
	var d_lr := absf(left - right)
	var d_tb := absf(top - bottom)
	var ok := d_lr <= MARGIN_TOL and d_tb <= MARGIN_TOL and left >= 0.0 and right >= 0.0 and top >= 0.0 and bottom >= 0.0
	print(
		"MEASURE %s tray=%s card=%s grid=%s host=%s left=%.3f right=%.3f top=%.3f bottom=%.3f dLR=%.3f dTB=%.3f painted=%d data=%d slots=%d cols=%d rows=%d ok=%s"
		% [
			tag,
			side,
			str(m["card"]),
			str(m["grid"]),
			str(m["host"]),
			left,
			right,
			top,
			bottom,
			d_lr,
			d_tb,
			tray.painted_count(),
			tray.data_count(),
			tray.visual_slot_count(),
			tray.grid_columns(),
			tray.grid_rows(),
			"Y" if ok else "N",
		]
	)
	return ok


func _print_clearance(tag: String, ui: Control) -> bool:
	var av_l: Rect2 = ui._avatar_left_frame.get_global_rect()
	var av_r: Rect2 = ui._avatar_right_frame.get_global_rect()
	var nm_l: Rect2 = ui._name_left.get_global_rect()
	var nm_r: Rect2 = ui._name_right.get_global_rect()
	var tr_l: Rect2 = ui._tray_left.get_global_rect()
	var tr_r: Rect2 = ui._tray_right.get_global_rect()
	var board_r: Rect2 = ui._board.get_global_rect()
	var gap_l: float = board_r.position.x - (tr_l.position.x + tr_l.size.x)
	var gap_r: float = tr_r.position.x - (board_r.position.x + board_r.size.x)
	var name_gap_l: float = tr_l.position.y - (nm_l.position.y + nm_l.size.y)
	var name_gap_r: float = tr_r.position.y - (nm_r.position.y + nm_r.size.y)
	var av_gap_l: float = nm_l.position.y - (av_l.position.y + av_l.size.y)
	var av_gap_r: float = nm_r.position.y - (av_r.position.y + av_r.size.y)
	var overlap := (
		_rects_overlap(tr_l, board_r, 2)
		or _rects_overlap(tr_r, board_r, 2)
		or _rects_overlap(tr_l, av_l, 2)
		or _rects_overlap(tr_r, av_r, 2)
		or _rects_overlap(tr_l, nm_l, 2)
		or _rects_overlap(tr_r, nm_r, 2)
	)
	print(
		"CLEARANCE %s trayL=%s trayR=%s board=%s gapL=%.3f gapR=%.3f nameGapL=%.3f nameGapR=%.3f avGapL=%.3f avGapR=%.3f overlap=%s names=%s/%s clock=%s skills=%s/%s"
		% [
			tag,
			str(tr_l),
			str(tr_r),
			str(board_r),
			gap_l,
			gap_r,
			name_gap_l,
			name_gap_r,
			av_gap_l,
			av_gap_r,
			"Y" if overlap else "N",
			ui._name_left.text,
			ui._name_right.text,
			ui._clock_label.text,
			ui._skill_btn_left.text if ui._skill_btn_left else "",
			ui._skill_btn_right.text if ui._skill_btn_right else "",
		]
	)
	return not overlap and gap_l > 0.0 and gap_r > 0.0


func _save(abs_out: String, fname: String) -> String:
	var path := abs_out.path_join(fname)
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", fname, " ", path, " size=", img.get_width(), "x", img.get_height())
	return path


func _make_ui(vp: Vector2i) -> Control:
	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size = Vector2(vp)
	root.add_child(ui)
	return ui


func _shot_at(abs_out: String, vp: Vector2i) -> bool:
	_resize_window(vp)
	await _clear_root()
	var ui: Control = _make_ui(vp)
	for _i in 12:
		await process_frame
	# 對上 Jacky 開局：左金金、右阿雞，棋力／窺車，開局暗棋。
	ui.player_b_username = "對手"
	ui.configure_character(MangqiCornerCast.Id.JINJIN, MangqiCornerCast.Id.AJI)
	ui._start_new(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVP)
	for _j in 8:
		await process_frame
	ui._status.text = ""
	ui._hide_warn_banner()
	ui._close_options()
	_freeze_clock(ui, 0)
	ui._refresh_seat_chrome()
	ui._refresh()
	for _k in 16:
		await process_frame
	_freeze_clock(ui, 0)
	var tag_empty := "empty_%dx%d" % [vp.x, vp.y]
	var ok := _print_margins(tag_empty, "left", ui._tray_left)
	ok = _print_margins(tag_empty, "right", ui._tray_right) and ok
	ok = _print_clearance(tag_empty, ui) and ok
	var suffix := "%dx%d" % [vp.x, vp.y]
	_save(abs_out, "classic_hud_gemini4_opening_empty_v7_%s_20261114.png" % suffix)

	_fill_trays(ui)
	_freeze_clock(ui, 83)
	ui._status.text = ""
	ui._hide_warn_banner()
	for _m in 12:
		await process_frame
	var tag_filled := "filled_%dx%d" % [vp.x, vp.y]
	ok = _print_margins(tag_filled, "left", ui._tray_left) and ok
	ok = _print_margins(tag_filled, "right", ui._tray_right) and ok
	ok = _print_clearance(tag_filled, ui) and ok
	_save(abs_out, "classic_hud_gemini4_overview_v7_%s_20261114.png" % suffix)
	return ok
