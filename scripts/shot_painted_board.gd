## Screenshot the painted ink board + 隸書 discs, then quit (or stay if --stay).
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var stay := false
	for a in OS.get_cmdline_user_args():
		if a == "--stay":
			stay = true
	get_root().size = Vector2i(1280, 800)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(Vector2i(1280, 800))
	DisplayServer.window_set_position(Vector2i(0, 0))

	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(ui)
	get_root().add_child(root)

	for _i in 8:
		await process_frame

	ui._start_new(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	await process_frame

	var board: MangqiBoard = ui.session.rules.board
	var revealed_adv_red := false
	var revealed_adv_black := false
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null:
				continue
			var show := false
			if p.type == MangqiPiece.Type.GENERAL:
				show = true
			elif p.type == MangqiPiece.Type.ADVISOR and p.color == MangqiPiece.ColorSide.RED and not revealed_adv_red:
				show = true
				revealed_adv_red = true
			elif p.type == MangqiPiece.Type.ADVISOR and p.color == MangqiPiece.ColorSide.BLACK and not revealed_adv_black:
				show = true
				revealed_adv_black = true
			elif p.type == MangqiPiece.Type.CHARIOT or p.type == MangqiPiece.Type.HORSE or p.type == MangqiPiece.Type.CANNON or p.type == MangqiPiece.Type.ELEPHANT or p.type == MangqiPiece.Type.SOLDIER:
				# Reveal one of each side so the contact set is visible, keep the rest face-down.
				show = _first_of(board, p)
			p.is_revealed = show
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.colors_assigned = true
	ui._selected = Vector2i(-1, -1)
	ui._refresh()
	# Select the red king cell so the ring is visible but the glyph stays the PNG.
	for y2 in MangqiBoard.HEIGHT:
		for x2 in MangqiBoard.WIDTH:
			var q: MangqiPiece = board.get_piece(x2, y2)
			if q != null and q.type == MangqiPiece.Type.GENERAL and q.color == MangqiPiece.ColorSide.RED:
				ui._selected = Vector2i(x2, y2)
				break
	ui._refresh()

	for _j in 12:
		await process_frame

	var errs: PackedStringArray = []
	var hidden_n := 0
	var face_n := 0
	var saw_red_king := false
	var saw_black_king := false
	var saw_red_adv := false
	var saw_red_bing := false
	if ui._board == null or ui._board._board_tex == null or ui._board._board_tex.texture == null:
		errs.append("board texture missing")
	else:
		var bp := str(ui._board._board_tex.texture.resource_path)
		print("BOARD_TEX ", bp)
		if not bp.ends_with("board-4x8.png"):
			errs.append("board tex path " + bp)
	for y3 in MangqiBoard.HEIGHT:
		for x3 in MangqiBoard.WIDTH:
			var cell = ui._board._cells[x3][y3]
			var p3: MangqiPiece = board.get_piece(x3, y3)
			if cell == null or cell.disc == null or p3 == null:
				continue
			var disc: Button = cell.disc
			if disc.text != "":
				errs.append("overlay text at %d,%d '%s'" % [x3, y3, disc.text])
			var art := disc.get_node_or_null("PieceArt") as TextureRect
			if art == null or art.texture == null:
				errs.append("no art %d,%d" % [x3, y3])
				continue
			var tp := str(art.texture.resource_path)
			if not p3.is_revealed:
				hidden_n += 1
				if not tp.ends_with("hidden.png"):
					errs.append("hidden path %s" % tp)
			else:
				face_n += 1
				var expect := str(ui._board._face_path(p3))
				if tp != expect and not tp.ends_with(expect.get_file()):
					errs.append("face %d,%d got %s want %s" % [x3, y3, tp, expect])
				if p3.type == MangqiPiece.Type.GENERAL and p3.color == MangqiPiece.ColorSide.RED:
					saw_red_king = tp.ends_with("red-shi.png")
				if p3.type == MangqiPiece.Type.GENERAL and p3.color == MangqiPiece.ColorSide.BLACK:
					saw_black_king = tp.ends_with("black-jiang.png")
				if p3.type == MangqiPiece.Type.ADVISOR and p3.color == MangqiPiece.ColorSide.RED:
					saw_red_adv = tp.ends_with("red-shi-advisor.png")
				if p3.type == MangqiPiece.Type.SOLDIER and p3.color == MangqiPiece.ColorSide.RED:
					saw_red_bing = tp.ends_with("red-bing.png")
					if tp.ends_with("red-zu.png") or tp.ends_with("black-zu.png"):
						errs.append("red soldier wrongly using zu art %s" % tp)
	if hidden_n < 1:
		errs.append("no hidden piece")
	if not saw_red_king:
		errs.append("red king not red-shi.png")
	if not saw_black_king:
		errs.append("black king not black-jiang.png")
	if not saw_red_adv:
		errs.append("red advisor not red-shi-advisor.png")
	if not saw_red_bing:
		errs.append("red soldier not red-bing.png")
	print("PIECE_COUNTS hidden=%d face=%d red_shi=%s black_jiang=%s red_advisor=%s red_bing=%s" % [hidden_n, face_n, saw_red_king, saw_black_king, saw_red_adv, saw_red_bing])

	var img: Image = get_root().get_viewport().get_texture().get_image()
	var path := abs_out.path_join("pieces_board.png")
	var save_err := img.save_png(path)
	print("SHOT_PAINTED ", path, " err=", save_err, " size=", img.get_width(), "x", img.get_height())
	var path14 := abs_out.path_join("pieces_ingame_wangxi_classic.png")
	var save_err14 := img.save_png(path14)
	print("SHOT_WANGXI ", path14, " err=", save_err14)

	if errs.size() > 0:
		for e in errs:
			push_error(e)
		print("PAINTED_BOARD_FAIL")
		quit(1)
		return
	print("PAINTED_BOARD_OK")
	if stay:
		print("STAYING_OPEN")
		return
	quit(0)

func _first_of(board: MangqiBoard, p: MangqiPiece) -> bool:
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var o: MangqiPiece = board.get_piece(x, y)
			if o == null:
				continue
			if o.type == p.type and o.color == p.color:
				return o == p
	return false
