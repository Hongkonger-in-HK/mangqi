## Smoke 2026-11-21: 冚棋經典雙欄 HUD + Jacky 淺木象棋盤 + 隸書棋。
## 不改規則。不上測試站。
extends SceneTree

const NO_CAST := "本模式不可用技能。"
const BLUE := Color("#2EB8F0")

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_KAM_CLASSIC_LAYOUT_20261121_FAIL ", msg)
	quit(1)

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

func _run() -> void:
	print("SMOKE_KAM_CLASSIC_LAYOUT_20261121_BEGIN")
	MangqiArtTheme.ensure_ui_font()
	var ui_script: Script = load("res://scripts/ui/kam_main_ui.gd")
	_assert(ui_script != null, "load kam_main_ui")
	var ui: Control = ui_script.new()
	root.add_child(ui)
	await process_frame
	await process_frame
	ui.configure_display_characters(MangqiCornerCast.Id.AJI)
	ui.start_configured_match(MangqiKamSession.Mode.PVAI, MangqiKamSession.AiLevel.HARD)
	await process_frame
	await process_frame
	await process_frame

	_assert(ui.session != null and ui.session.rules != null, "session")
	_assert(ui.session.has_started, "started")
	_assert(ui._resign_btn != null and str(ui._resign_btn.text).find("認輸") >= 0, "resign")
	_assert(ui._options_btn != null and str(ui._options_btn.text).find("選項") >= 0, "options")
	_assert(ui.get("_draw_btn") == null, "must not add a 求和 button this round")
	_assert(ui._no_cast_label != null, "_no_cast_label missing")
	_assert(ui._no_cast_label.visible, "no-cast label must stay visible")
	_assert(str(ui._no_cast_label.text).find(NO_CAST) >= 0, "no-cast text")
	_assert(ui.get("_log") == null, "戰報 panel must be removed")
	_assert(ui._tray_left != null and ui._tray_right != null, "classic trays")
	_assert(ui._tray_left.data_count() == 0 and ui._tray_right.data_count() == 0, "opening trays empty")
	_assert(ui._action_left != null and ui._action_left.visible, "opening left action visible (紅先行)")
	_assert(ui._action_right == null or not ui._action_right.visible, "opening right action hidden")
	var left_c: int = ui._action_color_for_side(true)
	var right_c: int = ui._action_color_for_side(false)
	_assert(left_c == int(MangqiKamPiece.ColorSide.RED), "left action is red, not blue")
	_assert(right_c == int(MangqiKamPiece.ColorSide.BLACK), "right action is black, not blue")
	_assert(left_c != -1 and right_c != -1, "never unassigned/blue")
	# Sample programmed action fill is not the unassigned cyan.
	var tex: Texture2D = MangqiClassicHudChrome.action_circle_texture(64, left_c)
	_assert(tex != null, "action tex")
	var img: Image = tex.get_image()
	var mid: Color = img.get_pixel(32, 32)
	var blue_d: float = _color_dist(mid, BLUE)
	var red_d: float = _color_dist(mid, MangqiClassicHudChrome.ACTION_FILL_RED)
	_assert(red_d < blue_d, "opening action fill closer to red than cyan: %s" % str(mid))

	_assert(ui._board != null, "board")
	_assert(str(ui._board.TEX_BOARD).find("board_xiangqi_jacky_20261121.png") >= 0, "new board path")
	_assert(ui._board.DRAW_PROGRAMMATIC_GRID == false, "must not draw programmatic grid")
	_assert(ui._board.DRAW_RIVER_TEXT == false, "must not draw river text")
	_assert(ui._board._tex_board != null, "board texture loaded")
	_assert(ui._board._grid_x.size() == 9 and ui._board._grid_y.size() == 10, "9x10 intersections")
	# lishu hidden + faces still referenced
	var hidden: Texture2D = ui._board._load_tex(ui._board.PIECE_ART_DIR + "hidden.png")
	_assert(hidden != null, "lishu hidden")
	var general: MangqiKamPiece = ui.session.rules.board.get_piece(4, 9)
	_assert(general != null and general.is_revealed, "red general revealed at opening")
	var gpath: String = ui._board._face_path(general)
	_assert(gpath.find("lishu/red-shi.png") >= 0, "red 帥 mapping unchanged: " + gpath)
	var bg: MangqiKamPiece = ui.session.rules.board.get_piece(4, 0)
	_assert(bg != null and bg.is_revealed, "black general revealed")
	_assert(ui._board._face_path(bg).find("lishu/black-jiang.png") >= 0, "black 將 mapping unchanged")

	var piece_n := 0
	var dark_n := 0
	for x in 9:
		for y in 10:
			var p: MangqiKamPiece = ui.session.rules.board.get_piece(x, y)
			if p == null:
				continue
			piece_n += 1
			if not p.is_revealed:
				dark_n += 1
	_assert(piece_n == 32, "32 pieces, got %d" % piece_n)
	_assert(dark_n == 30, "30 hidden, got %d" % dark_n)

	var bad_btns: PackedStringArray = []
	_collect_skillish_buttons(ui, bad_btns)
	_assert(bad_btns.is_empty(), "usable skill/cast buttons: " + ",".join(bad_btns))

	# Reveal: red soldier-slot (0,6) advances to (0,5).
	if ui._ai_timer:
		ui._ai_timer.stop()
	var dark: MangqiKamPiece = ui.session.rules.board.get_piece(0, 6)
	_assert(dark != null and not dark.is_revealed, "dark at soldier slot")
	var mv := MangqiKamMove.new(0, 6, 0, 5)
	_assert(ui.session.rules.is_legal(mv), "soldier-slot advance legal")
	ui._try_move(mv)
	await process_frame
	await process_frame
	var moved: MangqiKamPiece = ui.session.rules.board.get_piece(0, 5)
	_assert(moved != null and moved.is_revealed, "revealed after first move")
	# After red moves, it is black's turn: right action visible and black, not blue.
	_assert(ui.session.rules.side_to_move == MangqiKamPiece.ColorSide.BLACK, "black to move after reveal")
	_assert(ui._action_right != null and ui._action_right.visible, "black action visible after red move")
	_assert(ui._action_left == null or not ui._action_left.visible, "red action hidden after red move")
	_assert(ui._action_color_for_side(false) == int(MangqiKamPiece.ColorSide.BLACK), "right stays black")
	_assert(ui._no_cast_label.visible and str(ui._no_cast_label.text).find(NO_CAST) >= 0, "no-cast still visible after reveal")

	# Options 返回 emits request_home
	var home_asked := {"v": false}
	ui.request_home.connect(func() -> void: home_asked["v"] = true)
	_assert(ui._return_btn != null, "options return")
	ui._on_options_return()
	_assert(home_asked["v"] == true, "返回 did not emit request_home")

	print("SMOKE_KAM_CLASSIC_LAYOUT_20261121_OK")
	quit(0)

func _color_dist(a: Color, b: Color) -> float:
	var dr := a.r - b.r
	var dg := a.g - b.g
	var db := a.b - b.b
	return sqrt(dr * dr + dg * dg + db * db)

func _collect_skillish_buttons(node: Node, out: PackedStringArray) -> void:
	if node is Button:
		var b: Button = node
		var t := str(b.text)
		var nm := str(b.name)
		var looks := (t.find("投能") >= 0 or t.find("技能") >= 0 or t.find("窺車") >= 0
			or t.find("回棋") >= 0 or nm.findn("skill") >= 0 or nm.findn("cast") >= 0)
		if looks and b.visible and not b.disabled:
			out.append("%s:%s" % [nm, t])
	for c in node.get_children():
		_collect_skillish_buttons(c, out)
