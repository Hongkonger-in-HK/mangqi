## Smoke: REVERT_CORNER_DRIVE — 確認無逼角路徑. SMOKE_REVERT_CORNER_DRIVE_OK
## Docs/AI_PATCH_REVERT_CORNER_DRIVE_20261103.md
## 前身 SMOKE_CORNER_DRIVE_SCALED_ONLY_OK／SMOKE_ENDGAME_CORNER_DRIVE_V2_OK 已廢；改 assert 卸除。
extends SceneTree

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_REVERT_CORNER_DRIVE_FAIL")
	quit(1)

func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var t: String = f.get_as_text()
	f.close()
	return t

func _init() -> void:
	var ok: bool = true

	# 1) helper 檔已刪
	if FileAccess.file_exists("res://scripts/ai/endgame_corner_drive.gd"):
		push_error("FAIL endgame_corner_drive.gd still exists")
		ok = false
	else:
		print("SRC_HELPER_GONE_OK")

	# 2) Scaled／Mid／Easy／match_session 無逼角掛入
	var paths: Array = [
		"res://scripts/ai/scaled_ai.gd",
		"res://scripts/ai/mid_ai.gd",
		"res://scripts/ai/easy_ai.gd",
		"res://scripts/match_session.gd",
	]
	for path in paths:
		var src: String = _read(path)
		if src.is_empty():
			push_error("FAIL missing " + path)
			ok = false
			continue
		if "MangqiEndgameCornerDrive" in src or "endgame_corner_drive" in src:
			push_error("FAIL %s still references corner drive" % path.get_file())
			ok = false
		elif "ENDGAME_CORNER_DRIVE" in src or "CORNER_DRIVE_SCALED_ONLY" in src:
			push_error("FAIL %s still mentions corner drive patch tags" % path.get_file())
			ok = false
		else:
			print("SRC_NO_CORNER_OK ", path.get_file())

	# 3) Mid／Easy 簽名無 chase（還原掛入前）
	var mid_src: String = _read("res://scripts/ai/mid_ai.gd")
	var easy_src: String = _read("res://scripts/ai/easy_ai.gd")
	if "chase: MangqiChaseDelay" in mid_src:
		push_error("FAIL mid_ai still has chase param")
		ok = false
	else:
		print("SRC_MID_NO_CHASE_PARAM_OK")
	if "chase: MangqiChaseDelay" in easy_src:
		push_error("FAIL easy_ai still has chase param")
		ok = false
	else:
		print("SRC_EASY_NO_CHASE_PARAM_OK")

	# 4) Scaled 仍保留禁長捉 chase_ref（勿誤刪）
	var scaled_src: String = _read("res://scripts/ai/scaled_ai.gd")
	if "var chase_ref" not in scaled_src or "_chase_would_lose" not in scaled_src:
		push_error("FAIL scaled lost chase/禁長捉 logic")
		ok = false
	else:
		print("SRC_SCALED_CHASE_KEEP_OK")
	if "major_lead" not in scaled_src or "mutual_trade_caps" not in scaled_src:
		push_error("FAIL scaled lost major_lead／mutual_trade")
		ok = false
	else:
		print("SRC_SCALED_MAJOR_MUTUAL_KEEP_OK")

	# 5) 執行層：Scaled／Mid／Easy 仍能選子（簡單盤）
	MangqiPiece.reset_id_counter()
	var b := MangqiBoard.new()
	# 紅將(0,0) 紅車(1,0) vs 黑將(7,3) — 合法靜步／翻子皆可
	var rg := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED)
	rg.is_revealed = true
	b.set_piece(0, 0, rg)
	var rc := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED)
	rc.is_revealed = true
	b.set_piece(1, 0, rc)
	var bg := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK)
	bg.is_revealed = true
	b.set_piece(7, 3, bg)

	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var scaled := MangqiScaledAi.new(rng, 5)
	var mid := MangqiMidAi.new(rng)
	var easy := MangqiEasyAi.new(rng)
	var ms: MangqiMove = scaled.choose_move(b, MangqiPiece.ColorSide.RED)
	var mm: MangqiMove = mid.choose_move(b, MangqiPiece.ColorSide.RED)
	var me: MangqiMove = easy.choose_move(b, MangqiPiece.ColorSide.RED)
	if ms == null or mm == null or me == null:
		push_error("FAIL choose_move returned null")
		ok = false
	else:
		print("RUNTIME_CHOOSE_OK scaled=%s mid=%s easy=%s" % [
			"%d,%d->%d,%d" % [ms.from_x, ms.from_y, ms.to_x, ms.to_y],
			"%d,%d->%d,%d" % [mm.from_x, mm.from_y, mm.to_x, mm.to_y],
			"%d,%d->%d,%d" % [me.from_x, me.from_y, me.to_x, me.to_y],
		])

	# 6) Sai→DIFF5 handoff 仍在、無逼角字樣於 sai
	var sai_src: String = _read("res://scripts/ai/sai_ai.gd")
	if "MangqiEndgameCornerDrive" in sai_src or "endgame_corner_drive" in sai_src:
		push_error("FAIL sai_ai references corner drive")
		ok = false
	else:
		print("SRC_SAI_NO_CORNER_OK")
	if "_scaled5.choose_move" not in sai_src or "chase_pass" not in sai_src:
		push_error("FAIL sai handoff／chase_pass broken")
		ok = false
	else:
		print("SRC_SAI_HANDOFF_CHASE_KEEP_OK")

	if ok:
		print("SMOKE_REVERT_CORNER_DRIVE_OK")
		quit(0)
	else:
		print("SMOKE_REVERT_CORNER_DRIVE_FAIL")
		quit(1)
