## Smoke 2026-11-21: stack classic HUD + Jacky 4x4 board + lishu faces.
## Does not force color_assigned. Does not publish.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_STACK_CLASSIC_LAYOUT_20261121_FAIL ", msg)
	quit(1)

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

func _run() -> void:
	print("SMOKE_STACK_CLASSIC_LAYOUT_20261121_BEGIN")
	MangqiArtTheme.ensure_ui_font()
	var ui_script: Script = load("res://scripts/ui/stack_main_ui.gd")
	_assert(ui_script != null, "load stack_main_ui")
	var ui: Control = ui_script.new()
	root.add_child(ui)
	await process_frame
	await process_frame
	ui.configure_character(MangqiCornerCast.Id.AJI)
	ui.start_configured_match(MangqiStackSession.Mode.PVAI)
	await process_frame
	await process_frame
	await process_frame

	_assert(ui.session != null and ui.session.rules != null, "session")
	_assert(not ui.session.rules.color_assigned, "opening must not be pre-assigned")
	_assert(ui._resign_btn != null and str(ui._resign_btn.text).find("認輸") >= 0, "resign")
	_assert(ui._draw_btn != null and str(ui._draw_btn.text).find("求和") >= 0 and ui._draw_btn.disabled, "draw disabled")
	_assert(ui._options_btn != null and str(ui._options_btn.text).find("選項") >= 0, "options")
	_assert(ui._skill_btn_left != null and str(ui._skill_btn_left.text).find("窺車") >= 0, "classic peek label")
	_assert(str(ui._skill_btn_left.text).find("（") < 0, "peek must not show count")
	_assert(ui._action_left != null and ui._action_left.visible, "opening left action visible")
	_assert(ui._action_right == null or not ui._action_right.visible, "opening right action hidden")
	_assert(ui._action_color_for_side(true) == -1, "opening action is neutral blue")
	_assert(ui._board != null and ui._board.board_init_ok, "board init: " + str(ui._board.board_init_error_zh if ui._board else "no board"))
	_assert(str(ui._board.TEX_BOARD).find("board_4x4_jacky_20261121.png") >= 0, "new board path")
	_assert(ui._board._tex_board != null, "board texture loaded")
	# lishu hidden + a red/black face
	_assert(ui._board._tex_hidden != null, "lishu hidden")
	var red_key := "R_%d" % MangqiPiece.Type.GENERAL
	var black_key := "B_%d" % MangqiPiece.Type.GENERAL
	_assert(ui._board._face_tex.has(red_key) and ui._board._face_tex.has(black_key), "lishu faces")
	# opening stacks already height 2
	var stacked := false
	for x in MangqiStackBoard.WIDTH:
		for y in MangqiStackBoard.HEIGHT:
			if ui.session.rules.board.height_at(x, y) >= 2:
				stacked = true
				break
	_assert(stacked, "opening should already have stacks")
	# compat smoke contract still holds for 阿雞
	_assert(ui._cast_chip != null and str(ui._cast_chip.text).find("阿雞") >= 0, "aji chip")
	_assert(ui._skill_btn != null and ui._skill_btn.visible and not ui._skill_btn.disabled, "aji compat btn")
	_assert(str(ui._skill_btn.text).find("窺車") >= 0, "aji compat label")

	# Real first flip, no forced 分色.
	if ui._ai_timer:
		ui._ai_timer.stop()
	var flipped := false
	var flip_color := -1
	for mv in ui.session.rules.get_legal_moves():
		var move := mv as MangqiStackMove
		if move == null or not move.is_flip():
			continue
		var before: MangqiPiece = ui.session.rules.board.top_at(move.from_x, move.from_y)
		ui._try_move(move)
		flipped = ui.session.rules.color_assigned
		if before:
			flip_color = int(before.color)
		break
	_assert(flipped, "first flip should assign color")
	await process_frame
	await process_frame
	_assert(ui._action_color_for_side(true) == int(MangqiPiece.ColorSide.RED) or ui._action_color_for_side(true) == int(MangqiPiece.ColorSide.BLACK), "after flip left is red or black")
	var left_c: int = ui._action_color_for_side(true)
	var right_c: int = ui._action_color_for_side(false)
	_assert(left_c != right_c and right_c >= 0, "after flip sides differ")
	print("SMOKE_STACK_CLASSIC_LAYOUT_20261121_FLIP_COLOR ", left_c, " first_flip_piece=", flip_color)
	print("SMOKE_STACK_CLASSIC_LAYOUT_20261121_OK")
	quit(0)
