## Screenshot: classic lishu light-wood set (14 faces + hidden) in-game.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	get_root().size = Vector2i(1280, 800)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(Vector2i(1280, 800))
	DisplayServer.window_set_position(Vector2i(0, 0))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(ui)
	for _i in 8:
		await process_frame

	ui._start_new(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVAI)
	await process_frame
	if ui._board != null:
		ui._board.set_board_color(MangqiBoard2DView.BOARD_LIGHT_WOOD)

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
				show = _first_of(board, p)
			p.is_revealed = show
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.colors_assigned = true
	ui._selected = Vector2i(-1, -1)
	ui._refresh()
	for y2 in MangqiBoard.HEIGHT:
		for x2 in MangqiBoard.WIDTH:
			var q: MangqiPiece = board.get_piece(x2, y2)
			if q != null and q.type == MangqiPiece.Type.GENERAL and q.color == MangqiPiece.ColorSide.RED:
				ui._selected = Vector2i(x2, y2)
				break
	ui._refresh()
	ui._status.text = "lishu 淺木底｜紅帥／紅仕｜明暗混排驗收"

	for _j in 14:
		await process_frame

	var errs: PackedStringArray = []
	var hidden_n := 0
	var face_n := 0
	var saw_red_king := false
	var saw_black_king := false
	var saw_red_adv := false
	var saw_red_bing := false

	# Path logic unchanged
	var sample_gen := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true)
	var sample_adv := MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true)
	var fp_gen: String = ui._board._face_path(sample_gen)
	var fp_adv: String = ui._board._face_path(sample_adv)
	print("FACE_PATH_RED_GEN ", fp_gen)
	print("FACE_PATH_RED_ADV ", fp_adv)
	if not fp_gen.ends_with("red-shi.png"):
		errs.append("red GENERAL path changed: " + fp_gen)
	if not fp_adv.ends_with("red-shi-advisor.png"):
		errs.append("red ADVISOR path changed: " + fp_adv)

	var must := [
		"res://assets/pieces/lishu/hidden.png",
		"res://assets/pieces/lishu/red-shi.png",
		"res://assets/pieces/lishu/red-shi-advisor.png",
		"res://assets/pieces/lishu/red-bing.png",
		"res://assets/pieces/lishu/black-jiang.png",
	]
	for mp in must:
		if not ResourceLoader.exists(mp):
			errs.append("missing resource " + mp)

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

	print("PIECE_COUNTS hidden=%d face=%d red_shi=%s black_jiang=%s red_advisor=%s red_bing=%s" % [
		hidden_n, face_n, saw_red_king, saw_black_king, saw_red_adv, saw_red_bing
	])

	var img: Image = get_root().get_viewport().get_texture().get_image()
	var path := abs_out.path_join("pieces_lishu_light_ingame.png")
	var save_err := img.save_png(path)
	print("SHOT_LISHU_LIGHT ", path, " err=", save_err, " size=", img.get_width(), "x", img.get_height())

	# Also save alias used in prior notes
	var path2 := abs_out.path_join("pieces_ingame_lishu_light.png")
	img.save_png(path2)
	print("SHOT_LISHU_LIGHT_ALIAS ", path2)

	if errs.size() > 0:
		for e in errs:
			push_error(e)
		print("LISHU_LIGHT_FAIL")
		quit(1)
		return
	print("LISHU_LIGHT_OK")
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
