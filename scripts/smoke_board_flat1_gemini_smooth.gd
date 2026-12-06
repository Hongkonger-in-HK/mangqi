## Smoke: classic board is Gemini flat-1 smooth-alpha scaled to 1600×900 (2026-11-10).
## SMOKE_BOARD_FLAT1_TRANSPARENT_OK is retired — do not treat it as sign-off.
extends SceneTree

const EXPECT_W := 1600
const EXPECT_H := 900
## Corner wedges (rounded-rect exterior) must stay fully transparent.
const CORNER_N := 32
## Cream of Gemini-board-flat-1 corners ≈ (243, 238, 226).
const CREAM := Vector3(243.0 / 255.0, 238.0 / 255.0, 226.0 / 255.0)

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

	var corner_opaque := 0
	var corner_max_a := 0.0
	var cream_ext_opaque := 0
	for rect in [
		[0, 0, CORNER_N, CORNER_N],
		[w - CORNER_N, 0, w, CORNER_N],
		[0, h - CORNER_N, CORNER_N, h],
		[w - CORNER_N, h - CORNER_N, w, h],
	]:
		for y in range(rect[1], rect[3]):
			for x in range(rect[0], rect[2]):
				var c := img.get_pixel(x, y)
				if c.a > corner_max_a:
					corner_max_a = c.a
				if c.a >= 0.08:
					corner_opaque += 1
				if c.a >= 0.78:
					var cream_dist := Vector3(c.r, c.g, c.b).distance_to(CREAM)
					if cream_dist <= (25.0 / 255.0) and c.b >= 0.80:
						cream_ext_opaque += 1

	var opaque := 0
	var acc := Vector3.ZERO
	# Optional mid-edge alpha gradient (board nearly fills the canvas; mid-edges are not 16px clear).
	var grad: Dictionary = {
		"top": [], "bot": [], "left": [], "right": [],
	}
	for i in 16:
		grad["top"].append(snapped(img.get_pixel(w / 2, i).a, 0.001))
		grad["bot"].append(snapped(img.get_pixel(w / 2, h - 1 - i).a, 0.001))
		grad["left"].append(snapped(img.get_pixel(i, h / 2).a, 0.001))
		grad["right"].append(snapped(img.get_pixel(w - 1 - i, h / 2).a, 0.001))
	for y in h:
		for x in w:
			var c2 := img.get_pixel(x, y)
			if c2.a >= 0.78:
				opaque += 1
				acc += Vector3(c2.r, c2.g, c2.b)

	var mean := Vector3.ZERO
	if opaque > 0:
		mean = acc / float(opaque)
	print("corner_%spx opaque(a>=0.08)=" % CORNER_N, corner_opaque, " max_a=", corner_max_a)
	print("cream_exterior_opaque=", cream_ext_opaque)
	print("opaque=", opaque, " opaque_mean_rgb=", mean, " mean255=", Vector3(mean.x * 255.0, mean.y * 255.0, mean.z * 255.0))
	print("edge_grad_top=", grad["top"])
	print("edge_grad_bot=", grad["bot"])
	print("edge_grad_left=", grad["left"])
	print("edge_grad_right=", grad["right"])

	if corner_opaque > 0:
		_fail("FAIL corner %spx not fully transparent count=%s max_a=%s" % [CORNER_N, corner_opaque, corner_max_a])
		return
	if cream_ext_opaque > 0:
		_fail("FAIL cream-like opaque pixels in exterior corners=%s" % cream_ext_opaque)
		return
	if opaque < int(float(w * h) * 0.50):
		_fail("FAIL opaque area too small %s" % opaque)
		return
	print("SMOKE_BOARD_FLAT1_GEMINI_SMOOTH_OK")
	quit(0)
