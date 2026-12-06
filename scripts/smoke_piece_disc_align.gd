## Smoke: face discs match hidden size; center opaque; corners transparent; radius ~hidden.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error(msg)
	quit(1)

func _eff_radius(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var cx := w / 2.0
	var cy := h / 2.0
	var sum := 0.0
	var n := 0
	var ang := 0
	while ang < 360:
		var rad := deg_to_rad(float(ang))
		var last := 0
		var t := 1
		while t < w:
			var x := int(round(cx + t * cos(rad)))
			var y := int(round(cy + t * sin(rad)))
			if x < 0 or y < 0 or x >= w or y >= h:
				last = t - 1
				break
			if img.get_pixel(x, y).a < 0.5:
				last = t - 1
				break
			t += 1
		sum += float(last)
		n += 1
		ang += 15
	return sum / float(n)

func _check_face(res_path: String, hidden_r: float, tol: float) -> void:
	var abs_path := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_path):
		_fail("FAIL missing %s" % res_path)
		return
	var img := Image.new()
	if img.load(abs_path) != OK:
		_fail("FAIL load %s" % res_path)
		return
	var w := img.get_width()
	var h := img.get_height()
	if w != h:
		_fail("FAIL %s not square" % res_path)
		return
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var center := img.get_pixel(w / 2, h / 2)
	if center.a < 0.75:
		_fail("FAIL %s center transparent" % res_path)
		return
	for p in [Vector2i(0, 0), Vector2i(w - 1, 0), Vector2i(0, h - 1), Vector2i(w - 1, h - 1)]:
		if img.get_pixel(p.x, p.y).a > 0.08:
			_fail("FAIL %s corner opaque" % res_path)
			return
	var r := _eff_radius(img)
	if absf(r - hidden_r) > tol:
		_fail("FAIL %s radius %.1f vs hidden %.1f" % [res_path, r, hidden_r])
		return
	print("CHECK_OK ", res_path, " ", w, "x", h, " r=", r)

func _hidden_r(res_path: String) -> float:
	var img := Image.new()
	img.load(ProjectSettings.globalize_path(res_path))
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return _eff_radius(img)

func _run() -> void:
	var hr := _hidden_r("res://assets/pieces/lishu/hidden.png")
	for n in [
		"red-shi.png", "red-shi-advisor.png", "red-xiang.png", "red-ma.png",
		"red-pao.png", "red-ju.png", "red-bing.png",
		"black-jiang.png", "black-shi.png", "black-xiang.png", "black-ma.png",
		"black-pao.png", "black-ju.png", "black-zu.png",
	]:
		_check_face("res://assets/pieces/lishu/%s" % n, hr, 4.0)
	var hr2 := _hidden_r("res://assets/stack/piece/piece_hidden_back.png")
	for n in [
		"face_red_shi.png", "face_red_bing.png", "face_black_jiang.png",
		"face_black_zu.png", "face_red_ju.png", "face_black_ma.png",
	]:
		_check_face("res://assets/stack/piece/%s" % n, hr2, 6.0)
	print("SMOKE_PIECE_DISC_ALIGN_OK")
	quit(0)
