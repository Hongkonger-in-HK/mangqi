## Smoke: four-mode board art is 4p river PNG, never classic board-4x8 fallback.
## Tag: SMOKE_FOUR_RIVER_ART_OK
extends SceneTree

func _fail(msg: String) -> void:
	push_error("SMOKE_FOUR_RIVER_ART_FAIL: " + msg)
	print("SMOKE_FOUR_RIVER_ART_FAIL: " + msg)
	quit(1)

func _init() -> void:
	call_deferred("_run")

func _tex_path(tex: Texture2D) -> String:
	if tex == null:
		return ""
	var p := str(tex.resource_path)
	if p != "":
		return p
	# ImageTexture fallback may lack resource_path; resolve via board helper cache keys.
	return ""

func _assert_four_art(board: MangqiBoard2DView, expect_label: String) -> bool:
	if board == null:
		_fail("board null")
		return false
	if not board._river_enabled:
		_fail("river not enabled label=%s" % expect_label)
		return false
	if board._river_label != expect_label:
		_fail("river label want=%s got=%s" % [expect_label, board._river_label])
		return false
	if board._board_tex == null or board._board_tex.texture == null:
		_fail("four _board_tex missing for %s" % expect_label)
		return false
	var tex: Texture2D = board._board_tex.texture
	var bp := _tex_path(tex)
	var want := board.FOUR_BOARD_HAN if expect_label == "漢界" else board.FOUR_BOARD_CHU
	# Prefer resource_path; also accept identity with _load_tex(want).
	var via_load: Texture2D = board._load_tex(want)
	var ok_path := bp.ends_with("board-4p-hanjie.png") or bp.ends_with("board-4p-chuhe.png") or bp == want
	var ok_same := via_load != null and tex == via_load
	if bp.find("board-4x8") >= 0:
		_fail("four mode still on classic board-4x8 path=%s label=%s" % [bp, expect_label])
		return false
	if not ok_path and not ok_same:
		_fail("four art not 4p path=%s want=%s label=%s" % [bp, want, expect_label])
		return false
	# Expected filename for label.
	if expect_label == "漢界" and bp != "" and not (bp.ends_with("board-4p-hanjie.png") or bp == board.FOUR_BOARD_HAN):
		_fail("漢界 should use hanjie art path=%s" % bp)
		return false
	if expect_label == "楚河" and bp != "" and not (bp.ends_with("board-4p-chuhe.png") or bp == board.FOUR_BOARD_CHU):
		_fail("楚河 should use chuhe art path=%s" % bp)
		return false
	print("FOUR_RIVER_ART_CHECK ok label=%s path=%s same_as_load=%s" % [expect_label, bp if bp != "" else "(cached)", ok_same])
	return true

func _run() -> void:
	# --- Direct board view ---
	var board_script: Script = load("res://scripts/ui/board_2d_view.gd")
	var board: MangqiBoard2DView = board_script.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.custom_minimum_size = Vector2(640, 400)
	root.add_child(board)
	for _i in 4:
		await process_frame
	# Classic default must be 4x8.
	if board._board_tex == null or board._board_tex.texture == null:
		_fail("classic board tex missing before river")
		return
	var classic_bp := _tex_path(board._board_tex.texture)
	if classic_bp != "" and classic_bp.find("board-4x8") < 0 and board._board_tex.texture != board._load_tex(board.BOARD_TEX_PATH):
		_fail("classic default unexpected path=%s" % classic_bp)
		return

	board.set_river_divider(true, "楚河")
	for _j in 3:
		await process_frame
	if not _assert_four_art(board, "楚河"):
		return

	board.set_river_divider(true, "漢界")
	for _k in 3:
		await process_frame
	if not _assert_four_art(board, "漢界"):
		return

	# Toggle off then on again (reopen / rematch path).
	board.set_river_divider(false, "")
	for _m in 2:
		await process_frame
	board.set_river_divider(true, "楚河")
	for _n in 3:
		await process_frame
	if not _assert_four_art(board, "楚河"):
		return

	# --- four_main_ui start path ---
	var ui_script: Script = load("res://scripts/ui/four_main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(ui)
	for _p in 6:
		await process_frame
	ui.start_configured_match(MangqiFourMatchSession.AiLevel.EASY, MangqiFourMatchSession.Mode.PVAI)
	for _q in 8:
		await process_frame
	var b2: MangqiBoard2DView = ui._board
	if b2 == null:
		_fail("four_main_ui._board null")
		return
	var label := str(ui.session.rules.divider_label)
	if label != "楚河" and label != "漢界":
		_fail("session divider_label=%s" % label)
		return
	if not b2._river_enabled:
		_fail("four_main_ui did not enable river")
		return
	if not _assert_four_art(b2, label):
		return
	# Rematch via _start_new keeps river.
	ui._start_new(MangqiFourMatchSession.AiLevel.EASY, MangqiFourMatchSession.Mode.PVAI)
	for _r in 6:
		await process_frame
	var label2 := str(ui.session.rules.divider_label)
	if not _assert_four_art(ui._board, label2):
		return

	print("SMOKE_FOUR_RIVER_ART_OK")
	quit(0)
