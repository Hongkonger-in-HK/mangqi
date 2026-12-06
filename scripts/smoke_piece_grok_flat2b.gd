## Smoke: Grok-flat-2b lishu discs + stack restored to _pre_gemini web (2026-11-09).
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

func _load_img(res_path: String) -> Image:
	var abs_path := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_path):
		_fail("FAIL missing %s" % res_path)
		return null
	var img := Image.new()
	if img.load(abs_path) != OK:
		_fail("FAIL load %s" % res_path)
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img

func _sha256_file(abs_path: String) -> String:
	var f := FileAccess.open(abs_path, FileAccess.READ)
	if f == null:
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(f.get_buffer(f.get_length()))
	return ctx.finish().hex_encode()

func _check_lishu_face(res_path: String, hidden_r: float) -> void:
	var img := _load_img(res_path)
	if img == null:
		return
	var w := img.get_width()
	var h := img.get_height()
	if w != h:
		_fail("FAIL %s not square" % res_path)
		return
	if img.get_pixel(w / 2, h / 2).a < 0.75:
		_fail("FAIL %s center transparent" % res_path)
		return
	for p in [Vector2i(0, 0), Vector2i(w - 1, 0), Vector2i(0, h - 1), Vector2i(w - 1, h - 1)]:
		if img.get_pixel(p.x, p.y).a > 0.08:
			_fail("FAIL %s corner opaque" % res_path)
			return
	var r := _eff_radius(img)
	if absf(r - hidden_r) > 4.0:
		_fail("FAIL %s radius %.1f vs hidden %.1f" % [res_path, r, hidden_r])
		return
	print("CHECK_OK ", res_path, " ", w, "x", h, " r=", r)

func _run() -> void:
	var hidden := _load_img("res://assets/pieces/lishu/hidden.png")
	if hidden == null:
		return
	var hr := _eff_radius(hidden)
	print("hidden_r=", hr)
	for n in [
		"red-shi.png", "red-shi-advisor.png", "red-xiang.png", "red-ma.png",
		"red-pao.png", "red-ju.png", "red-bing.png",
		"black-jiang.png", "black-shi.png", "black-xiang.png", "black-ma.png",
		"black-pao.png", "black-ju.png", "black-zu.png",
	]:
		_check_lishu_face("res://assets/pieces/lishu/%s" % n, hr)

	var pre := ProjectSettings.globalize_path("res://assets/stack/piece/_pre_gemini_20261109")
	var cur := ProjectSettings.globalize_path("res://assets/stack/piece")
	for n in [
		"face_red_shi.png", "face_red_shi_advisor.png", "face_red_xiang.png",
		"face_red_ma.png", "face_red_pao.png", "face_red_ju.png", "face_red_bing.png",
		"face_black_jiang.png", "face_black_shi.png", "face_black_xiang.png",
		"face_black_ma.png", "face_black_pao.png", "face_black_ju.png", "face_black_zu.png",
		"piece_hidden_back.png", "piece_side_albedo.png",
	]:
		var a := _sha256_file("%s/%s" % [pre, n])
		var b := _sha256_file("%s/%s" % [cur, n])
		if a.is_empty() or b.is_empty() or a != b:
			_fail("FAIL stack hash mismatch %s" % n)
			return
		print("STACK_HASH_OK ", n)

	var red_g := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true)
	var red_a := MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true)
	var red_e := MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true)
	var red_s := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)
	var blk_g := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true)
	var blk_a := MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true)
	var blk_e := MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, true)
	var blk_s := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true)
	var expect := {
		red_g: "帥", red_a: "仕", red_e: "相", red_s: "兵",
		blk_g: "將", blk_a: "士", blk_e: "象", blk_s: "卒",
	}
	for p in expect.keys():
		var got: String = p.display_name()
		var want: String = expect[p]
		if got != want:
			_fail("FAIL display_name want=%s got=%s" % [want, got])
			return
	print("GLYPH_LOCK_OK")
	print("SMOKE_PIECE_GROK_FLAT2B_OK")
	quit(0)
