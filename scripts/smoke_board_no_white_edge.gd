## Smoke: board outer edge has no bright opaque fringe (2026-11-09).
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error(msg)
	quit(1)

func _count_bright_fringe(abs_path: String, outer_n: int = 8) -> Dictionary:
	var img := Image.new()
	if img.load(abs_path) != OK:
		_fail("FAIL load %s" % abs_path)
		return {}
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var bright_opq_edge := 0
	var bright_opq_adj_trans := 0
	var opaque := 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			var near_canvas_edge := x < outer_n or y < outer_n or x >= w - outer_n or y >= h - outer_n
			var is_bright := c.r >= 0.86 and c.g >= 0.82 and c.a >= 0.78
			if is_bright and near_canvas_edge:
				bright_opq_edge += 1
			if c.a >= 0.78:
				opaque += 1
				var adj_t := false
				for d in dirs:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx < 0 or ny < 0 or nx >= w or ny >= h:
						continue
					if img.get_pixel(nx, ny).a < 0.08:
						adj_t = true
						break
				if adj_t and is_bright:
					bright_opq_adj_trans += 1
	var corner_a := img.get_pixel(0, 0).a
	return {
		"bright_opq_edge": bright_opq_edge,
		"bright_opq_adj_trans": bright_opq_adj_trans,
		"corner_a": corner_a,
		"opaque": opaque,
		"w": w,
		"h": h,
	}

func _run() -> void:
	var classic := ProjectSettings.globalize_path("res://assets/board/board-4x8.png")
	var st: Dictionary = _count_bright_fringe(classic, 8)
	print("classic ", st)
	if float(st.get("corner_a", 1.0)) > 0.05:
		_fail("FAIL classic corner not transparent")
		return
	if int(st.get("bright_opq_edge", 99)) > 0:
		_fail("FAIL classic bright opaque on canvas edge=%s" % st.get("bright_opq_edge"))
		return
	if int(st.get("bright_opq_adj_trans", 99)) > 0:
		_fail("FAIL classic bright opaque adj transparent=%s" % st.get("bright_opq_adj_trans"))
		return
	print("SMOKE_BOARD_NO_WHITE_EDGE_OK")
	quit(0)
