## Smoke: hidden discs are square, center-opaque, corner-transparent (round mask).
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error(msg)
	quit(1)

func _check_png(res_path: String) -> void:
	var abs_path := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_path):
		_fail("FAIL missing %s" % res_path)
		return
	var img := Image.new()
	var err := img.load(abs_path)
	if err != OK:
		_fail("FAIL load %s err=%s" % [res_path, err])
		return
	var w := img.get_width()
	var h := img.get_height()
	if w != h:
		_fail("FAIL %s not square %sx%s" % [res_path, w, h])
		return
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var cx := w / 2
	var cy := h / 2
	var center := img.get_pixel(cx, cy)
	if center.a < 0.75:
		_fail("FAIL %s center transparent a=%s" % [res_path, center.a])
		return
	for p in [Vector2i(0, 0), Vector2i(w - 1, 0), Vector2i(0, h - 1), Vector2i(w - 1, h - 1)]:
		var c := img.get_pixel(p.x, p.y)
		if c.a > 0.08:
			_fail("FAIL %s corner opaque at %s a=%s" % [res_path, p, c.a])
			return
	print("CHECK_OK ", res_path, " ", w, "x", h)

func _run() -> void:
	_check_png("res://assets/pieces/lishu/hidden.png")
	_check_png("res://assets/stack/piece/piece_hidden_back.png")
	print("SMOKE_HIDDEN_DISC_ROUND_OK")
	quit(0)
