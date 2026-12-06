## Smoke: classic board is flat-1 pixels with cream exterior fully transparent (2026-11-10).
extends SceneTree

const EXPECT_W := 1600
const EXPECT_H := 900
const OUTER_N := 16
## Cream of Gemini-board-flat-1 corners ≈ (243, 238, 226).
const CREAM := Vector3(243.0 / 255.0, 238.0 / 255.0, 226.0 / 255.0)
## Old drifted live opaque mean was ≈ 182/137/87; new must stay near the source wood.
const MIN_MEAN := Vector3(0.82, 0.72, 0.48)  # ≈ 209/184/122, well above 182/137/87

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error(msg)
	quit(1)

func _run() -> void:
	var path := ProjectSettings.globalize_path("res://assets/board/board-4x8.png")
	var img := Image.new()
	if img.load(path) != OK:
		_fail("FAIL load %s" % path)
		return
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	print("classic size=", w, "x", h, " path=", path)
	if w != EXPECT_W or h != EXPECT_H:
		_fail("FAIL size %sx%s expected %sx%s" % [w, h, EXPECT_W, EXPECT_H])
		return

	var corner_as: Array[float] = [
		img.get_pixel(0, 0).a,
		img.get_pixel(w - 1, 0).a,
		img.get_pixel(0, h - 1).a,
		img.get_pixel(w - 1, h - 1).a,
	]
	print("corner_alpha=", corner_as)
	for ca in corner_as:
		if ca > 0.02:
			_fail("FAIL corner not transparent a=%s" % ca)
			return

	var edge_max_a := 0.0
	var edge_opaque := 0
	var cream_opaque := 0
	var opaque := 0
	var acc := Vector3.ZERO
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			var near_edge := x < OUTER_N or y < OUTER_N or x >= w - OUTER_N or y >= h - OUTER_N
			if near_edge:
				if c.a > edge_max_a:
					edge_max_a = c.a
				if c.a >= 0.08:
					edge_opaque += 1
			if c.a >= 0.78:
				opaque += 1
				acc += Vector3(c.r, c.g, c.b)
				var cream_dist := Vector3(c.r, c.g, c.b).distance_to(CREAM)
				# cream-like and fairly neutral (not warm wood highlight)
				if cream_dist <= (25.0 / 255.0) and c.b >= 0.80:
					cream_opaque += 1

	var mean := Vector3.ZERO
	if opaque > 0:
		mean = acc / float(opaque)
	print("edge_max_a=", edge_max_a, " edge_a>=0.08=", edge_opaque)
	print("opaque=", opaque, " cream_opaque=", cream_opaque)
	print("opaque_mean_rgb=", mean, " mean255=", Vector3(mean.x * 255.0, mean.y * 255.0, mean.z * 255.0))

	if edge_opaque > 0:
		_fail("FAIL outer %spx not fully transparent count=%s max_a=%s" % [OUTER_N, edge_opaque, edge_max_a])
		return
	if cream_opaque > 0:
		_fail("FAIL cream-like opaque pixels=%s" % cream_opaque)
		return
	if opaque < int(float(w * h) * 0.35):
		_fail("FAIL opaque area too small %s" % opaque)
		return
	if mean.x < MIN_MEAN.x or mean.y < MIN_MEAN.y or mean.z < MIN_MEAN.z:
		_fail("FAIL opaque mean too dark (possible old live / recolor) %s" % mean)
		return
	print("SMOKE_BOARD_FLAT1_TRANSPARENT_OK")
	quit(0)
