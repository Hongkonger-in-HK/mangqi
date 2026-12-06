## Smoke: REVERT_DIFF5_CHASE_WARN_ONCE — 確認 warn-once 已卸. SMOKE_REVERT_DIFF5_CHASE_WARN_ONCE_OK
## Docs/AI_PATCH_REVERT_DIFF5_CHASE_WARN_ONCE_20261103.md
## 前身 SMOKE_DIFF5_CHASE_WARN_ONCE_OK 已廢；改 assert 卸除。
extends SceneTree

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_REVERT_DIFF5_CHASE_WARN_ONCE_FAIL")
	quit(1)

func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var t: String = f.get_as_text()
	f.close()
	return t

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	# 1) 原始碼：warn-once helper／分支已卸；禁長捉／major／mutual 保留；逼角不回掛
	var scaled_src: String = _read("res://scripts/ai/scaled_ai.gd")
	if scaled_src.is_empty():
		push_error("FAIL missing scaled_ai.gd"); ok = false
	else:
		if "_quiet_sticks_to_pursuit_target" in scaled_src:
			push_error("FAIL _quiet_sticks_to_pursuit_target still present"); ok = false
		elif "DIFF5_CHASE_WARN_ONCE" in scaled_src or "AI_PATCH_DIFF5_CHASE_WARN_ONCE" in scaled_src:
			push_error("FAIL scaled still mentions DIFF5_CHASE_WARN_ONCE"); ok = false
		elif "aggression >= 5 and chase_ref.warning_count >= 1" in scaled_src:
			push_error("FAIL agr5+warn>=1 early-return branch still present"); ok = false
		elif "可改捉別子" in scaled_src:
			push_error("FAIL warn-once comment remnant"); ok = false
		else:
			print("SRC_WARN_ONCE_GONE_OK")

		if "var chase_ref" not in scaled_src or "_chase_would_lose" not in scaled_src or "_chase_ban_quiet" not in scaled_src:
			push_error("FAIL scaled lost chase／禁長捉"); ok = false
		else:
			print("SRC_CHASE_BAN_KEEP_OK")

		if "major_lead" not in scaled_src or "_mutual_trade_completes" not in scaled_src or "sai_v8_legacy" not in scaled_src:
			push_error("FAIL scaled lost major_lead／mutual／sai_v8_legacy"); ok = false
		else:
			print("SRC_MAJOR_MUTUAL_V8_KEEP_OK")

		if "MangqiEndgameCornerDrive" in scaled_src or "endgame_corner_drive" in scaled_src:
			push_error("FAIL corner drive reintroduced in scaled"); ok = false
		else:
			print("SRC_NO_CORNER_OK")

	for p in [
		"res://scripts/ai/mid_ai.gd",
		"res://scripts/ai/easy_ai.gd",
	]:
		var t: String = _read(p)
		if "endgame_corner_drive" in t or "MangqiEndgameCornerDrive" in t or "_quiet_sticks_to_pursuit_target" in t:
			push_error("FAIL remnant in %s" % p.get_file()); ok = false
		else:
			print("SRC_PEER_CLEAN_OK ", p.get_file())

	# 2) 行為：warn≥1＋agr5 仍走舊 hot／extends 禁（貼同一目標＝禁），且不會因 warn-once 分支「放行改貼別敵」而繞過 hot
	MangqiPiece.reset_id_counter()
	var board := MangqiBoard.new()
	board.clear()
	var ch := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var tg := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true)
	board.set_piece(2, 0, ch)
	board.set_piece(2, 2, tg)
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	board.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	board.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	board.set_piece(5, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))

	var chase := MangqiChaseDelay.new()
	chase.warning_count = 1
	chase.current_pursuit_side = int(MangqiPiece.ColorSide.RED)
	chase.current_pursuit_chaser_id = ch.id
	chase.current_pursuit_target_id = tg.id
	chase.pursuit_streak = 5

	var stick_same := MangqiMove.new(2, 0, 2, 1, false, false)
	if not MangqiBoard.are_adjacent(2, 1, 2, 2):
		push_error("FAIL setup adj"); ok = false
	else:
		var ai5 := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
		ai5.chase_ref = chase
		if not ai5._chase_ban_quiet(board, stick_same, MangqiPiece.ColorSide.RED):
			push_error("FAIL agr5 should still ban quiet extend via hot path after revert"); ok = false
		else:
			print("AGR5_HOT_BAN_SAME_OK")

		# has_method 不應存在 warn-once helper
		if ai5.has_method("_quiet_sticks_to_pursuit_target"):
			push_error("FAIL runtime still has _quiet_sticks_to_pursuit_target"); ok = false
		else:
			print("RUNTIME_NO_QUIET_STICKS_OK")

	# 3) Sai→DIFF5 handoff 仍可選步＋傳 chase（禁長捉路徑在）
	var rng := RandomNumberGenerator.new()
	rng.seed = 44001
	var sai := MangqiSaiAi.new(rng)
	sai.moves_made = 20
	sai.handoff_enabled = true
	sai.handoff_target = "diff5"
	var mv: MangqiMove = sai.choose_move(board, MangqiPiece.ColorSide.RED, chase)
	if mv == null or not sai.last_handoff_diff5:
		push_error("FAIL Sai→DIFF5 handoff broken"); ok = false
	else:
		print("SAI_HANDOFF_DIFF5_OK move=%s" % _fmt(mv))

	# 4) 簡單盤 agr5 仍能選
	MangqiPiece.reset_id_counter()
	var b2 := MangqiBoard.new()
	b2.clear()
	var rg := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true)
	var rc := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var bg := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true)
	b2.set_piece(0, 0, rg)
	b2.set_piece(1, 0, rc)
	b2.set_piece(7, 3, bg)
	var ai_plain := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	var mp: MangqiMove = ai_plain.choose_move(b2, MangqiPiece.ColorSide.RED)
	if mp == null:
		push_error("FAIL plain choose null"); ok = false
	else:
		print("RUNTIME_CHOOSE_OK")

	if ok:
		print("SMOKE_REVERT_DIFF5_CHASE_WARN_ONCE_OK")
		quit(0)
	else:
		print("SMOKE_REVERT_DIFF5_CHASE_WARN_ONCE_FAIL")
		quit(1)

func _fmt(m: MangqiMove) -> String:
	if m == null:
		return "null"
	if m.is_flip:
		return "FLIP(%d,%d)" % [m.from_x, m.from_y]
	if m.is_capture:
		return "CAP(%d,%d)->(%d,%d)" % [m.from_x, m.from_y, m.to_x, m.to_y]
	return "Q(%d,%d)->(%d,%d)" % [m.from_x, m.from_y, m.to_x, m.to_y]
