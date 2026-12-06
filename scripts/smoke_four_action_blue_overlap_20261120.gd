## 2026-11-20: 四人首步藍鍵（未強制分色）；行動鍵不可蓋頭像／選取圈。
extends SceneTree

const OK := "SMOKE_FOUR_ACTION_BLUE_OVERLAP_20261120_OK"
const FAIL := "SMOKE_FOUR_ACTION_BLUE_OVERLAP_20261120_FAIL"

var _dead: bool = false

func _fail(msg: String) -> void:
	if _dead:
		return
	_dead = true
	push_error(FAIL + ": " + msg)
	print(FAIL + ": " + msg)
	quit(1)

func _assert(cond: bool, msg: String) -> bool:
	if _dead:
		return false
	if not cond:
		_fail(msg)
		return false
	return true

func _init() -> void:
	call_deferred("_run")

func _wait(n: int = 4) -> void:
	for _i in n:
		await process_frame

func _run() -> void:
	MangqiArtTheme.ensure_ui_font()
	_test_opening_color_logic()
	if _dead:
		return
	await _test_real_openings_blue()
	if _dead:
		return
	await _test_badge_no_overlap()
	if _dead:
		return
	print(OK)
	quit(0)


func _center_of_action_tex(color_side: int) -> Color:
	var tex: Texture2D = MangqiClassicHudChrome.action_circle_texture(128, color_side)
	return tex.get_image().get_pixel(64, 64)


func _is_blue_action(c: Color) -> bool:
	# Neutral candy is BTN_ACTION #2EB8F0 (cyan/blue), not red or black.
	return c.b > 0.55 and c.b > c.r + 0.15 and c.r < 0.55


func _test_opening_color_logic() -> void:
	var ui_script: Script = load("res://scripts/ui/four_main_ui.gd")
	var ui = ui_script.new()
	ui.empty_seats_are_ai = false
	ui.seat_usernames = ["", "", "", ""]
	# No session yet: treat as unassigned.
	_assert(ui._seat_piece_color(0) == -1, "no session → no seat color")
	ui.free()
	var neu := _center_of_action_tex(-1)
	var red := _center_of_action_tex(int(MangqiPiece.ColorSide.RED))
	var blk := _center_of_action_tex(int(MangqiPiece.ColorSide.BLACK))
	_assert(_is_blue_action(neu), "neutral 行動鍵 must stay blue, got %s" % neu)
	_assert(red.r > 0.55 and red.r > red.b + 0.2, "post-flip red fill")
	_assert((0.2126 * blk.r + 0.7152 * blk.g + 0.0722 * blk.b) < 0.28, "post-flip black fill")
	print("ACTION_NEUTRAL_BLUE_LOGIC_OK")


func _size_window(vp: Vector2i) -> void:
	var root := get_root()
	var win := root as Window
	if win:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		win.content_scale_size = Vector2i(0, 0)
		win.size = vp
	root.size = vp
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(vp)


func _start_school(duo: bool, pairing: int, id_a: int, id_b: int) -> Control:
	_size_window(Vector2i(1600, 900))
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(home)
	home.size = Vector2(1600, 900)
	home.start_school_flow_match(1, duo, 1, id_a, id_b, pairing)
	return home


func _badge_center_color(badge: Control) -> Color:
	if badge == null:
		return Color(0, 0, 0, 0)
	var art := badge.get_node_or_null("art") as TextureRect
	if art == null or art.texture == null:
		return Color(0, 0, 0, 0)
	var img: Image = art.texture.get_image()
	if img == null:
		return Color(0, 0, 0, 0)
	return img.get_pixel(img.get_width() / 2, img.get_height() / 2)


func _test_real_openings_blue() -> void:
	var cases: Array = [
		{"name": "solo", "duo": false, "pairing": -1, "a": MangqiCornerCast.Id.AJI, "b": -1},
		{"name": "coop", "duo": true, "pairing": 0, "a": MangqiCornerCast.Id.JINJIN, "b": MangqiCornerCast.Id.AJI},
		{"name": "versus", "duo": true, "pairing": 1, "a": MangqiCornerCast.Id.JINJIN, "b": MangqiCornerCast.Id.LONGGE},
	]
	for c in cases:
		var home: Control = _start_school(bool(c["duo"]), int(c["pairing"]), int(c["a"]), int(c["b"]))
		await _wait(12)
		var ui = home._four_match_ui
		_assert(ui != null, "%s four HUD missing" % c["name"])
		if _dead:
			return
		if ui._ai_timer:
			ui._ai_timer.stop()
		_assert(ui.session != null and not ui.session.colors_assigned(), "%s opening must not be 分色 yet" % c["name"])
		for seat in 4:
			_assert(ui._seat_piece_color(seat) == -1, "%s seat %d color before flip" % [c["name"], seat])
		ui._style_action_badges()
		ui._refresh_action_badges()
		await _wait(4)
		var badge: Control = ui._action_badges[0]
		_assert(badge != null and badge.visible, "%s seat 0 行動 should be visible at opening" % c["name"])
		var col: Color = _badge_center_color(badge)
		_assert(_is_blue_action(col), "%s opening 行動鍵 must be blue, got %s" % [c["name"], col])
		var lab := badge.get_node_or_null("label") as Label
		_assert(lab != null and lab.visible and lab.text == "行動", "%s 「行動」visible" % c["name"])
		get_root().remove_child(home)
		home.free()
		print("OPENING_BLUE_OK mode=%s" % c["name"])


func _overlap_area(a: Rect2, b: Rect2) -> float:
	var i := a.intersection(b)
	if i.size.x <= 0.0 or i.size.y <= 0.0:
		return 0.0
	return i.size.x * i.size.y


func _test_badge_no_overlap() -> void:
	var casts := [
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.LETIAN,
		MangqiCornerCast.Id.LONGGE,
	]
	for vp in [Vector2i(1280, 800), Vector2i(1600, 900)]:
		_size_window(vp)
		var ui_script: Script = load("res://scripts/ui/four_main_ui.gd")
		var ui: Control = ui_script.new()
		ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		get_root().add_child(ui)
		ui.size = Vector2(vp)
		ui.configure_empty_seats_are_ai(false)
		ui.configure_seats(["", "", "", ""])
		ui.start_configured_match(
			MangqiFourMatchSession.AiLevel.EASY,
			MangqiFourMatchSession.Mode.PVAI,
			"",
			casts
		)
		if ui._ai_timer:
			ui._ai_timer.stop()
		# Opening (no forced 分色): still check geometry.
		await _wait(10)
		_assert(not ui.session.colors_assigned(), "start_configured_match must not pre-assign colours")
		# Also after a real first flip, re-check geometry for every acting seat.
		_flip_first_hidden(ui)
		await _wait(4)
		_assert(ui.session.colors_assigned(), "first flip should assign colours at %s" % vp)
		for seat in 4:
			ui.session.rules.phase = seat
			ui._refresh_action_badges()
			await _wait(3)
			var badge: Control = ui._action_badges[seat]
			var frame: Panel = ui._seat_frames[seat]
			_assert(badge != null and badge.visible, "seat %d badge visible at %s" % [seat, vp])
			if _dead:
				return
			var br: Rect2 = badge.get_global_rect()
			var fr: Rect2 = frame.get_global_rect()
			var view := Rect2(ui.global_position, ui.size)
			_assert(br.position.x >= view.position.x - 0.5, "seat %d x0 out at %s" % [seat, vp])
			_assert(br.position.y >= view.position.y - 0.5, "seat %d y0 out at %s" % [seat, vp])
			_assert(br.end.x <= view.end.x + 0.5, "seat %d x1 out at %s br=%s view=%s" % [seat, vp, br, view])
			_assert(br.end.y <= view.end.y + 0.5, "seat %d y1 out at %s" % [seat, vp])
			var face_hit: float = _overlap_area(br, fr)
			_assert(face_hit <= 1.0, "seat %d badge covers avatar/ring at %s overlap=%s br=%s fr=%s" % [seat, vp, face_hit, br, fr])
			var board_r: Rect2 = ui._board.get_global_rect()
			var board_hit: float = _overlap_area(br, board_r)
			_assert(board_hit < 8.0, "seat %d badge covers board at %s overlap=%s" % [seat, vp, board_hit])
		get_root().remove_child(ui)
		ui.free()
		print("BADGE_NO_OVERLAP_OK size=%s" % vp)


func _flip_first_hidden(ui: Control) -> void:
	if ui == null or ui.session == null:
		return
	ui.session.rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	var board: MangqiBoard = ui.session.rules.board
	for x in 4:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or p.is_revealed:
				continue
			var ok: bool = ui.session.try_player_move(MangqiMove.new(x, y, x, y, true, false))
			print("FLIP_AT ", x, ",", y, " ok=", ok, " assigned=", ui.session.colors_assigned())
			return
