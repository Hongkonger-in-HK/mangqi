## Headless: 吃子列紅黑各 2×8；被吃打交叉；左右對稱。
extends SceneTree

func _fail(msg: String) -> void:
	push_error("SMOKE_CAPTURED_TRAY_FAIL: " + msg)
	print("SMOKE_CAPTURED_TRAY_FAIL")
	quit(1)

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var tray_script: Script = load("res://scripts/ui/captured_tray.gd")
	var tray = tray_script.new()
	tray.size = Vector2(1280, 64)
	root.add_child(tray)
	await process_frame
	await process_frame
	tray._layout_slots()

	if tray._slots.size() != 32:
		_fail("slot count %d" % tray._slots.size())
		return

	# Red first 16, black next 16; each 2×8 row-major.
	var red_n := 0
	var black_n := 0
	for s in tray._slots:
		if s["color"] == MangqiPiece.ColorSide.RED:
			red_n += 1
		else:
			black_n += 1
	if red_n != 16 or black_n != 16:
		_fail("color split red=%d black=%d" % [red_n, black_n])
		return

	var first_red = tray._slots[0]
	var first_black = tray._slots[16]
	if first_red["color"] != MangqiPiece.ColorSide.RED or first_red["type"] != MangqiPiece.Type.GENERAL:
		_fail("red side order")
		return
	if first_black["color"] != MangqiPiece.ColorSide.BLACK or first_black["type"] != MangqiPiece.Type.GENERAL:
		_fail("black side order")
		return
	# Row/col cover 2×8 per side
	for side_off in [0, 16]:
		var seen_rc := {}
		for i in 16:
			var s = tray._slots[side_off + i]
			var key := "%d_%d" % [int(s["row"]), int(s["col"])]
			if seen_rc.has(key):
				_fail("duplicate row/col at side_off %d" % side_off)
				return
			seen_rc[key] = true
			if int(s["row"]) < 0 or int(s["row"]) > 1 or int(s["col"]) < 0 or int(s["col"]) > 7:
				_fail("bad row/col %s" % key)
				return

	# Block symmetry: same side_w, equal gap to mid, matching row/col within each block.
	var mid: float = float(tray._slots[0]["mid_x"])
	var side_w: float = float(tray._slots[0]["side_w"])
	var slot := 28.0
	var expect_side := 8.0 * slot + 7.0 * 2.0
	if absf(side_w - expect_side) > 0.1:
		_fail("side_w unexpected %s" % str(side_w))
		return
	# Red right edge and black left edge equidistant from mid (= MID_GAP/2).
	var red_right := -1.0e9
	var black_left := 1.0e9
	for i in 16:
		var r = tray._slots[i]
		var b = tray._slots[16 + i]
		if int(r["row"]) != int(b["row"]) or int(r["col"]) != int(b["col"]):
			_fail("row/col mismatch at %d" % i)
			return
		if absf(float(r["layout_y"]) - float(b["layout_y"])) > 0.1:
			_fail("y mismatch at %d" % i)
			return
		# Within-block: same col offset from each block origin
		var r_local: float = float(r["layout_x"]) - float(r["origin_x"])
		var b_origin: float = float(b["origin_x"]) + side_w + 16.0  # MID_GAP
		var b_local: float = float(b["layout_x"]) - b_origin
		if absf(r_local - b_local) > 0.6:
			_fail("local col offset mismatch i=%d r=%.2f b=%.2f" % [i, r_local, b_local])
			return
		red_right = maxf(red_right, float(r["layout_x"]) + slot)
		black_left = minf(black_left, float(b["layout_x"]))
	var gap_r: float = mid - red_right
	var gap_b: float = black_left - mid
	if absf(gap_r - gap_b) > 0.6 or gap_r < 0.0:
		_fail("mid gap asymmetric gr=%.2f gb=%.2f mid=%.2f" % [gap_r, gap_b, mid])
		return

	var board := MangqiBoard.new()
	board.setup_initial()
	tray.sync_from_board(board)
	var crossed0 := 0
	for s in tray._slots:
		if (s["cross"] as CanvasItem).visible:
			crossed0 += 1
	if crossed0 != 0:
		_fail("opening should have 0 crosses got %d" % crossed0)
		return

	board.clear()
	var bag_types := [
		[MangqiPiece.Type.GENERAL, 1],
		[MangqiPiece.Type.CHARIOT, 2],
		[MangqiPiece.Type.HORSE, 2],
		[MangqiPiece.Type.CANNON, 2],
		[MangqiPiece.Type.ADVISOR, 2],
		[MangqiPiece.Type.ELEPHANT, 2],
		[MangqiPiece.Type.SOLDIER, 5],
	]
	var x := 0
	var y := 0
	for color in [MangqiPiece.ColorSide.BLACK, MangqiPiece.ColorSide.RED]:
		for pair in bag_types:
			var t: int = pair[0]
			var n: int = pair[1]
			if color == MangqiPiece.ColorSide.RED and t == MangqiPiece.Type.SOLDIER:
				n = 4
			for _i in n:
				if x >= MangqiBoard.WIDTH:
					x = 0
					y += 1
				if y >= MangqiBoard.HEIGHT:
					_fail("board full while placing")
					return
				board.set_piece(x, y, MangqiPiece.new(t, color, true))
				x += 1
	tray.sync_from_board(board)
	var crossed := 0
	var red_zu_crossed := 0
	for s in tray._slots:
		if (s["cross"] as CanvasItem).visible:
			crossed += 1
			if s["color"] == MangqiPiece.ColorSide.RED and s["type"] == MangqiPiece.Type.SOLDIER:
				red_zu_crossed += 1
	if crossed != 1 or red_zu_crossed != 1:
		_fail("expected 1 red soldier cross got crossed=%d red_zu=%d" % [crossed, red_zu_crossed])
		return

	print("SMOKE_CAPTURED_TRAY_OK two_row red/black 2x8 symmetric")
	quit(0)
