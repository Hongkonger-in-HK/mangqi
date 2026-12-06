## Smoke: 超Sai 標籤＝現有 Sai≥20→DIFF5（handoff20）。SMOKE_CHAO_SAI_LABEL_OK
## Docs/AI_PATCH_CHAO_SAI_RR_NINE_20261103.md
## 僅確認路徑；不改 HANDOFF_MOVES／選單／Elo／Web。
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	# 0) 原始碼仍 HANDOFF_MOVES=20 → Scaled(5)
	var f := FileAccess.open("res://scripts/ai/sai_ai.gd", FileAccess.READ)
	if f == null:
		push_error("FAIL open sai_ai.gd"); ok = false
		_finish(ok)
		return
	var src: String = f.get_as_text()
	f.close()
	if "const HANDOFF_MOVES: int = 20" not in src:
		push_error("FAIL HANDOFF_MOVES want 20"); ok = false
	if "MangqiScaledAi.new(_rng, 5)" not in src:
		push_error("FAIL sai_ai missing ScaledAi(_, 5) handoff"); ok = false
	else:
		print("SRC_CHAO_SAI_HANDOFF20_OK")

	# 1) sim 九機腳本含 chao_sai／sai_handoff20 別名
	var fsim := FileAccess.open("res://scripts/sim_nine_way_rr_chao_sai.gd", FileAccess.READ)
	if fsim == null:
		push_error("FAIL open sim_nine_way_rr_chao_sai.gd"); ok = false
	else:
		var ssim: String = fsim.get_as_text()
		fsim.close()
		if "chao_sai" not in ssim:
			push_error("FAIL sim missing chao_sai id"); ok = false
		elif "sai_handoff20" not in ssim:
			push_error("FAIL sim missing sai_handoff20 alias"); ok = false
		elif "sai_handoff" not in ssim:
			push_error("FAIL sim missing sai_handoff kind"); ok = false
		else:
			print("SIM_CHAO_SAI_LABEL_OK")

	# 2) 運行時：mm=19 仍 Sai；mm=20 → DIFF5（超Sai 路徑）
	MangqiPiece.reset_id_counter()
	var shb := MangqiBoard.new()
	shb.clear()
	shb.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	shb.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	shb.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, false))
	shb.set_piece(4, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, false))
	shb.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, false))
	shb.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	shb.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, false))

	var sai19 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai19.handoff_enabled = true
	sai19.handoff_target = "diff5"
	sai19.moves_made = 19
	var m19: MangqiMove = sai19.choose_move(shb, MangqiPiece.ColorSide.RED)
	if m19 == null or sai19.last_handoff_diff5:
		push_error("FAIL chao_sai mm=19 must stay Sai"); ok = false
	else:
		print("CHAO_SAI_STAY_AT_19_OK")

	var sai20 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai20.handoff_enabled = true
	sai20.handoff_target = "diff5"
	sai20.moves_made = 20
	var m20: MangqiMove = sai20.choose_move(shb, MangqiPiece.ColorSide.RED)
	if m20 == null or not sai20.last_handoff_diff5:
		push_error("FAIL chao_sai mm=20 must DIFF5"); ok = false
	elif sai20._scaled5 == null or not (sai20._scaled5 is MangqiScaledAi):
		push_error("FAIL chao_sai mm=20 must hold ScaledAi"); ok = false
	elif int((sai20._scaled5 as MangqiScaledAi).aggression) != 5:
		push_error("FAIL chao_sai Scaled agr want 5"); ok = false
	else:
		print("CHAO_SAI_DIFF5_AT_20_OK")

	# 3) 純 Sai 關 handoff 不轉 DIFF5
	var pure := MangqiSaiAi.new(RandomNumberGenerator.new())
	pure.handoff_enabled = false
	pure.handoff_target = "none"
	pure.moves_made = 20
	var mp: MangqiMove = pure.choose_move(shb, MangqiPiece.ColorSide.RED)
	if mp == null or pure.last_handoff_diff5 or pure._scaled5 != null:
		push_error("FAIL pure Sai must not handoff at 20"); ok = false
	else:
		print("PURE_SAI_NO_HANDOFF_OK")

	if int(MangqiSaiAi.HANDOFF_MOVES) != 20:
		push_error("FAIL HANDOFF_MOVES want 20"); ok = false
	else:
		print("HANDOFF_MOVES_20_OK")

	_finish(ok)

func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_CHAO_SAI_LABEL_OK")
		quit(0)
	else:
		print("SMOKE_CHAO_SAI_LABEL_FAIL")
		quit(1)
