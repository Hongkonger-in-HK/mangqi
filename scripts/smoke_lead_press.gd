## Smoke: LeadPress／雙優勢圍獵已關閉. SMOKE_LEAD_PRESS_OFF_OK
## Docs/AI_PATCH_CANCEL_LEAD_PRESS_HUNT_20261101.md
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	# 1) 模組已移除
	if FileAccess.file_exists("res://scripts/ai/lead_press.gd"):
		push_error("FAIL lead_press.gd still present")
		ok = false
	else:
		print("LEAD_PRESS_FILE_GONE_OK")

	# 2) Mid／Scaled 原始碼無掛入
	for path in ["res://scripts/ai/mid_ai.gd", "res://scripts/ai/scaled_ai.gd"]:
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			push_error("FAIL open %s" % path)
			ok = false
			continue
		var txt: String = f.get_as_text()
		f.close()
		if "MangqiLeadPress" in txt or "lead_press" in txt:
			push_error("FAIL %s still references LeadPress" % path)
			ok = false
		else:
			print("NO_LEAD_HOOK_OK ", path.get_file())

	# 3) Mid／Scaled 仍可選步（領先中局局面不崩）
	MangqiPiece.reset_id_counter()
	var b := MangqiBoard.new()
	b.clear()
	# Red 6 / Black 4 midgame, no dark
	b.set_piece(3, 2, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	b.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	b.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	b.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	b.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	var lead: int = b.count_pieces(MangqiPiece.ColorSide.RED) - b.count_pieces(MangqiPiece.ColorSide.BLACK)
	if lead < 2:
		push_error("FAIL setup lead=%d" % lead)
		ok = false

	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var mid := MangqiMidAi.new(rng)
	mid.moves_made = 20
	var mv: MangqiMove = mid.choose_move(b, MangqiPiece.ColorSide.RED)
	if mv == null:
		push_error("FAIL Mid choose_move null")
		ok = false
	else:
		print("MID_CHOOSE_WITHOUT_LEAD_PRESS_OK")

	for agr in [1, 2, 4, 5]:
		var sc := MangqiScaledAi.new(rng, agr)
		sc.moves_made = 20
		var sm: MangqiMove = sc.choose_move(b, MangqiPiece.ColorSide.RED)
		if sm == null:
			push_error("FAIL Scaled DIFF%d null" % agr)
			ok = false
	print("SCALED_CHOOSE_WITHOUT_LEAD_PRESS_OK")

	# 4) ClassDB 無 MangqiLeadPress
	if ClassDB.class_exists("MangqiLeadPress"):
		push_error("FAIL MangqiLeadPress still registered")
		ok = false
	else:
		print("LEAD_PRESS_CLASS_GONE_OK")

	if ok:
		print("SMOKE_LEAD_PRESS_OFF_OK")
		quit(0)
	else:
		print("SMOKE_LEAD_PRESS_OFF_FAIL")
		quit(1)
