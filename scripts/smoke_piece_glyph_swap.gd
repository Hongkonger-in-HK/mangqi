## Smoke: piece glyph swap 帥／仕／相 + asset presence (2026-11-09).
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error(msg)
	quit(1)

func _run() -> void:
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
			_fail("FAIL display_name want=%s got=%s type=%s color=%s" % [want, got, p.type, p.color])
			return

	var lishu := [
		"red-shi.png", "red-shi-advisor.png", "red-xiang.png", "red-bing.png",
		"red-ju.png", "red-ma.png", "red-pao.png",
		"black-jiang.png", "black-shi.png", "black-xiang.png", "black-zu.png",
		"black-ju.png", "black-ma.png", "black-pao.png", "hidden.png",
	]
	for f in lishu:
		var path := "res://assets/pieces/lishu/%s" % f
		if not FileAccess.file_exists(ProjectSettings.globalize_path(path)):
			_fail("FAIL missing lishu %s" % path)
			return

	var stack := [
		"face_red_shi.png", "face_red_shi_advisor.png", "face_red_xiang.png", "face_red_bing.png",
		"face_red_ju.png", "face_red_ma.png", "face_red_pao.png",
		"face_black_jiang.png", "face_black_shi.png", "face_black_xiang.png", "face_black_zu.png",
		"face_black_ju.png", "face_black_ma.png", "face_black_pao.png", "piece_hidden_back.png",
	]
	for f2 in stack:
		var path2 := "res://assets/stack/piece/%s" % f2
		if not FileAccess.file_exists(ProjectSettings.globalize_path(path2)):
			_fail("FAIL missing stack %s" % path2)
			return

	# No 師 from red general
	if red_g.display_name() == "師":
		_fail("FAIL red general still 師")
		return

	print("SMOKE_PIECE_GLYPH_SWAP_OK")
	quit(0)
