## Headless: write Docs/art_palette.png with color swatches + labels.
extends SceneTree

func _init() -> void:
	var path := ProjectSettings.globalize_path("res://Docs/art_palette.png")
	_make_palette(path)
	print("ART_PALETTE_OK ", path)
	quit(0)

func _make_palette(path: String) -> void:
	# Groups: 紅帥 / 黑將 / 暗 / HUD
	var groups: Array = [
		{
			"title": "FlatDisc",
			"swatches": [
				{"name": "face", "hex": "#FFFFFF"},
				{"name": "faceSel", "hex": "#E8FFF8"},
				{"name": "redGly", "hex": "#E85F69"},
				{"name": "redRim", "hex": "#E85F69"},
				{"name": "blkGly", "hex": "#2A2A30"},
				{"name": "blkRim", "hex": "#3A3A42"},
			],
		},
		{
			"title": "Dark",
			"swatches": [
				{"name": "face", "hex": "#46464E"},
				{"name": "glyph", "hex": "#2A2A30"},
				{"name": "rim", "hex": "#2A2A30"},
			],
		},
		{
			"title": "Board",
			"swatches": [
				{"name": "white", "hex": "#FFFFFF"},
				{"name": "ltGray", "hex": "#E8E8EC"},
				{"name": "cream", "hex": "#FAFAFC"},
			],
		},
		{
			"title": "HUD",
			"swatches": [
				{"name": "bg.deep", "hex": "#121214"},
				{"name": "bg.panel", "hex": "#1C1C20"},
				{"name": "panelElev", "hex": "#292930"},
				{"name": "text", "hex": "#E8E8EC"},
				{"name": "muted", "hex": "#8A8A92"},
				{"name": "teal", "hex": "#78C8B4"},
				{"name": "warn", "hex": "#E86E74"},
				{"name": "ok", "hex": "#6BCB8E"},
			],
		},
	]

	var pad := 24
	var sw := 72
	var sh := 72
	var gap := 12
	var title_h := 36
	var label_h := 22
	var group_gap := 28
	var max_cols := 8
	var rows_needed := 0
	for g in groups:
		var n: int = (g["swatches"] as Array).size()
		var cols: int = mini(n, max_cols)
		var row_count: int = int(ceil(float(n) / float(cols)))
		rows_needed += 1 + row_count  # title + swatch rows (approx height calc below)

	# Compute canvas size
	var content_w := max_cols * sw + (max_cols - 1) * gap
	var w := pad * 2 + content_w
	var h := pad * 2 + 48  # header
	for g in groups:
		var n2: int = (g["swatches"] as Array).size()
		var cols2: int = mini(n2, max_cols)
		var rc: int = int(ceil(float(n2) / float(cols2)))
		h += title_h + rc * (sh + label_h + 8) + group_gap
	h += 40  # board strip

	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color("#121214"))

	# Header bar
	_fill_rect(img, Rect2i(0, 0, w, 48), Color("#1C1C20"))
	_draw_label_block(img, "Mangqi ART — Style C Modern Minimal", 16, 14, Color("#78C8B4"))

	var y := pad + 48
	for g in groups:
		_draw_label_block(img, str(g["title"]), pad, y, Color("#E8E8EC"))
		y += title_h
		var swatches: Array = g["swatches"]
		var cols3: int = mini(swatches.size(), max_cols)
		var i := 0
		while i < swatches.size():
			var col := i % cols3
			if col == 0 and i > 0:
				y += sh + label_h + 8
			var x := pad + col * (sw + gap)
			var s: Dictionary = swatches[i]
			var c := Color(str(s["hex"]))
			_fill_rect(img, Rect2i(x, y, sw, sh), c)
			# rim
			_stroke_rect(img, Rect2i(x, y, sw, sh), Color("#E8E8EC"), 2)
			_draw_label_block(img, "%s\n%s" % [str(s["name"]), str(s["hex"])], x, y + sh + 2, Color("#8A8A92"))
			i += 1
		y += sh + label_h + 8 + group_gap

	# Board presets + wood discs
	_draw_label_block(img, "board presets", pad, y - group_gap + 4, Color("#C4A574"))
	_fill_rect(img, Rect2i(pad + 120, y - group_gap, 80, 28), Color("#FFFFFF"))
	_stroke_rect(img, Rect2i(pad + 120, y - group_gap, 80, 28), Color("#888888"), 1)
	_fill_rect(img, Rect2i(pad + 204, y - group_gap, 80, 28), Color("#E8E8EC"))
	_fill_rect(img, Rect2i(pad + 288, y - group_gap, 80, 28), Color("#FAFAFC"))

	var chip_y := mini(y + 8, h - 56)
	_draw_piece_chip(img, pad, chip_y, "Shi", Color("#E8FFF8"), Color("#E85F69"), Color("#E85F69"))
	_draw_piece_chip(img, pad + 90, chip_y, "Jiang", Color("#FFFFFF"), Color("#2A2A30"), Color("#3A3A42"))
	_draw_piece_chip(img, pad + 180, chip_y, "Dark", Color("#46464E"), Color("#2A2A30"), Color("#2A2A30"))

	var err := img.save_png(path)
	if err != OK:
		push_error("save_png failed: %s" % err)
		quit(1)

func _fill_rect(img: Image, r: Rect2i, c: Color) -> void:
	for yy in range(r.position.y, r.position.y + r.size.y):
		for xx in range(r.position.x, r.position.x + r.size.x):
			if xx >= 0 and yy >= 0 and xx < img.get_width() and yy < img.get_height():
				img.set_pixel(xx, yy, c)

func _stroke_rect(img: Image, r: Rect2i, c: Color, thickness: int) -> void:
	for t in thickness:
		for xx in range(r.position.x, r.position.x + r.size.x):
			_set_px(img, xx, r.position.y + t, c)
			_set_px(img, xx, r.position.y + r.size.y - 1 - t, c)
		for yy in range(r.position.y, r.position.y + r.size.y):
			_set_px(img, r.position.x + t, yy, c)
			_set_px(img, r.position.x + r.size.x - 1 - t, yy, c)

func _set_px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)

func _draw_label_block(img: Image, text: String, x: int, y: int, color: Color) -> void:
	## Tiny 3x5 bitmap font for ASCII + draw CJK as colored bars with hex tag fallback.
	## For CJK titles we stamp a solid accent bar and rely on hex/name under swatches;
	## also overlay a readable approximation using ImageFont-less block letters for ASCII.
	var lines := text.split("\n")
	var ly := y
	for line in lines:
		_draw_text_line(img, line, x, ly, color)
		ly += 11

func _draw_text_line(img: Image, text: String, x: int, y: int, color: Color) -> void:
	var cx := x
	for i in text.length():
		var ch := text.unicode_at(i)
		if ch < 128:
			_draw_glyph5x7(img, ch, cx, y, color)
			cx += 6
		else:
			# CJK / wide: draw a 10x10 filled chip with a 2px rim so the label area is visible;
			# put a small pattern so groups remain distinguishable in the PNG reference.
			var cell := 10
			for yy in cell:
				for xx in cell:
					var on := ((xx + yy + ch) % 3) != 0
					if on:
						_set_px(img, cx + xx, y + yy, color)
			cx += cell + 2

func _draw_glyph5x7(img: Image, code: int, x: int, y: int, color: Color) -> void:
	## Minimal ASCII subset for hex labels / names.
	var glyphs := {
		32: [],  # space
		35: [0x14, 0x3E, 0x14, 0x3E, 0x14],  # #
		45: [0x08, 0x08, 0x08, 0x08, 0x08],  # -
		46: [0x00, 0x00, 0x00, 0x00, 0x10],  # .
		47: [0x02, 0x04, 0x08, 0x10, 0x20],  # /
		48: [0x1C, 0x22, 0x22, 0x22, 0x1C],
		49: [0x08, 0x18, 0x08, 0x08, 0x1C],
		50: [0x1C, 0x02, 0x1C, 0x20, 0x3E],
		51: [0x1C, 0x02, 0x0C, 0x02, 0x1C],
		52: [0x24, 0x24, 0x3E, 0x04, 0x04],
		53: [0x3E, 0x20, 0x3C, 0x02, 0x3C],
		54: [0x1C, 0x20, 0x3C, 0x22, 0x1C],
		55: [0x3E, 0x02, 0x04, 0x08, 0x08],
		56: [0x1C, 0x22, 0x1C, 0x22, 0x1C],
		57: [0x1C, 0x22, 0x1E, 0x02, 0x1C],
		65: [0x1C, 0x22, 0x3E, 0x22, 0x22],
		66: [0x3C, 0x22, 0x3C, 0x22, 0x3C],
		67: [0x1C, 0x20, 0x20, 0x20, 0x1C],
		68: [0x3C, 0x22, 0x22, 0x22, 0x3C],
		69: [0x3E, 0x20, 0x3C, 0x20, 0x3E],
		70: [0x3E, 0x20, 0x3C, 0x20, 0x20],
		71: [0x1C, 0x20, 0x2E, 0x22, 0x1C],
		72: [0x22, 0x22, 0x3E, 0x22, 0x22],
		73: [0x1C, 0x08, 0x08, 0x08, 0x1C],
		76: [0x20, 0x20, 0x20, 0x20, 0x3E],
		77: [0x22, 0x36, 0x2A, 0x22, 0x22],
		78: [0x22, 0x32, 0x2A, 0x26, 0x22],
		79: [0x1C, 0x22, 0x22, 0x22, 0x1C],
		80: [0x3C, 0x22, 0x3C, 0x20, 0x20],
		82: [0x3C, 0x22, 0x3C, 0x28, 0x24],
		84: [0x3E, 0x08, 0x08, 0x08, 0x08],
		85: [0x22, 0x22, 0x22, 0x22, 0x1C],
		86: [0x22, 0x22, 0x22, 0x14, 0x08],
		87: [0x22, 0x22, 0x2A, 0x36, 0x22],
		88: [0x22, 0x14, 0x08, 0x14, 0x22],
		89: [0x22, 0x14, 0x08, 0x08, 0x08],
		95: [0x00, 0x00, 0x00, 0x00, 0x3E],  # _
		97: [0x00, 0x1C, 0x02, 0x1E, 0x22],  # a.. reuse uppercase where missing
	}
	# Map a-z to A-Z patterns if missing
	var key := code
	if code >= 97 and code <= 122 and not glyphs.has(code):
		key = code - 32
	if not glyphs.has(key):
		# unknown: small block
		_fill_rect(img, Rect2i(x, y, 4, 7), color)
		return
	var cols: Array = glyphs[key]
	for col_i in cols.size():
		var bits: int = cols[col_i]
		for row in 7:
			if (bits >> (6 - row)) & 1:
				_set_px(img, x + col_i, y + row, color)

func _draw_piece_chip(img: Image, x: int, y: int, _label: String, face: Color, _glyph: Color, rim: Color) -> void:
	_fill_rect(img, Rect2i(x, y, 64, 40), face)
	_stroke_rect(img, Rect2i(x, y, 64, 40), rim, 3)
	# center glyph color bar (stand-in for 帥/將/暗 character)
	_fill_rect(img, Rect2i(x + 22, y + 10, 20, 20), _glyph)
