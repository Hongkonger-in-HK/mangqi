## Smoke: board asset swap 2026-11-09 — classic / four / stack wood / kam no river glyphs.
## Tag: SMOKE_BOARD_ASSET_SWAP_OK
extends SceneTree

func _fail(msg: String) -> void:
	push_error("SMOKE_BOARD_ASSET_SWAP_FAIL: " + msg)
	print("SMOKE_BOARD_ASSET_SWAP_FAIL: " + msg)
	quit(1)

func _init() -> void:
	call_deferred("_run")

func _check_png(res_path: String, want_w: int, want_h: int) -> void:
	var abs_path := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_path):
		_fail("missing %s" % res_path)
		return
	var img := Image.new()
	var err := img.load(abs_path)
	if err != OK:
		_fail("load %s err=%s" % [res_path, err])
		return
	if img.get_width() != want_w or img.get_height() != want_h:
		_fail("%s size %sx%s want %sx%s" % [res_path, img.get_width(), img.get_height(), want_w, want_h])
		return
	print("CHECK_PNG_OK ", res_path, " ", want_w, "x", want_h)

func _run() -> void:
	_check_png("res://assets/board/board-4x8.png", 1600, 900)
	_check_png("res://assets/board/board-4p-chuhe.png", 1280, 800)
	_check_png("res://assets/board/board-4p-hanjie.png", 1280, 800)
	_check_png("res://assets/stack/board/board_4x4_wood_only.png", 2048, 2048)

	# kam_board_view must not draw 楚河／漢界 glyphs in _draw path.
	var kam_src := FileAccess.get_file_as_string("res://scripts/ui/kam_board_view.gd")
	if kam_src.find("楚 河") >= 0 or kam_src.find("漢 界") >= 0 or kam_src.find("\"楚河\"") >= 0:
		_fail("kam_board_view still contains 楚河／漢界 draw strings")
		return
	if kam_src.find("#F5D79B") < 0:
		_fail("kam_board_view missing flat-1 wood color #F5D79B")
		return
	print("CHECK_KAM_NO_RIVER_GLYPH_OK")

	# classic board tex loads
	var board_script: Script = load("res://scripts/ui/board_2d_view.gd")
	var board: MangqiBoard2DView = board_script.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.custom_minimum_size = Vector2(640, 400)
	root.add_child(board)
	for _i in 4:
		await process_frame
	if board._board_tex == null or board._board_tex.texture == null:
		_fail("classic board tex missing")
		return
	var classic := board._load_tex(board.BOARD_TEX_PATH)
	if classic == null:
		_fail("BOARD_TEX_PATH load null")
		return
	print("CHECK_CLASSIC_TEX_OK")

	board.set_river_divider(true, "楚河")
	for _j in 3:
		await process_frame
	if board._board_tex.texture == null:
		_fail("four chuhe tex missing")
		return
	var chu := board._load_tex(board.FOUR_BOARD_CHU)
	if chu == null or board._board_tex.texture != chu:
		_fail("four mode not on chuhe art")
		return
	board.set_river_divider(true, "漢界")
	for _k in 3:
		await process_frame
	var han := board._load_tex(board.FOUR_BOARD_HAN)
	if han == null or board._board_tex.texture != han:
		_fail("four mode not on hanjie art")
		return
	print("CHECK_FOUR_TEX_OK")

	print("SMOKE_BOARD_ASSET_SWAP_OK")
	quit(0)
