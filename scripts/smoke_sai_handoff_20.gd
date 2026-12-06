## Smoke: Sai moves_made≥20 → Scaled agr=5（難度5）. SMOKE_SAI_HANDOFF_20_OK
## Docs/AI_PATCH_SAI_HANDOFF_20_20261103.md
## 原 ≥10 改 ≥20（HANDOFF_MOVES）；第20手前仍 Sai、第20手後交 DIFF5。
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	# 0) 原始碼：HANDOFF_MOVES=20；handoff 目標仍 Scaled(5)
	var f := FileAccess.open("res://scripts/ai/sai_ai.gd", FileAccess.READ)
	if f == null:
		push_error("FAIL open sai_ai.gd"); ok = false
		_finish(ok)
		return
	var src: String = f.get_as_text()
	f.close()
	if "const HANDOFF_MOVES: int = 20" not in src:
		push_error("FAIL HANDOFF_MOVES want 20"); ok = false
	if "moves_made >= HANDOFF_MOVES" not in src:
		push_error("FAIL choose_move must gate on HANDOFF_MOVES"); ok = false
	if "MangqiScaledAi.new(_rng, 5)" not in src:
		push_error("FAIL sai_ai missing ScaledAi(_, 5) handoff"); ok = false
	if 'var handoff_target: String = "diff5"' not in src:
		push_error("FAIL sai_ai default handoff_target not diff5"); ok = false
	if "sai_v8_legacy = true" not in src:
		push_error("FAIL sai handoff missing sai_v8_legacy"); ok = false
	else:
		print("SRC_HANDOFF_MOVES_20_OK")

	# 1) mm=19 仍 Sai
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
	var sai_h19 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai_h19.handoff_enabled = true
	sai_h19.moves_made = 19
	var mh19: MangqiMove = sai_h19.choose_move(shb, MangqiPiece.ColorSide.RED)
	if mh19 == null or sai_h19.last_handoff_diff5:
		push_error("FAIL mm=19 must stay Sai got %s handoff=%s" % [str(mh19), sai_h19.last_handoff_diff5]); ok = false
	elif sai_h19._scaled5 != null:
		push_error("FAIL mm=19 must not build _scaled5"); ok = false
	elif sai_h19.moves_made != 20:
		push_error("FAIL mm after19 want 20 got %d" % sai_h19.moves_made); ok = false
	else:
		print("SAI_HANDOFF_STAY_SAI_AT_19_OK")

	# 1b) mm=10 仍 Sai（原 handoff 點已延後；§8.11 可仍跑，但不得 DIFF5）
	var sai_h10 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai_h10.handoff_enabled = true
	sai_h10.moves_made = 10
	var mh10: MangqiMove = sai_h10.choose_move(shb, MangqiPiece.ColorSide.RED)
	if mh10 == null or sai_h10.last_handoff_diff5:
		push_error("FAIL mm=10 must stay Sai (no DIFF5) got %s handoff=%s" % [str(mh10), sai_h10.last_handoff_diff5]); ok = false
	elif sai_h10._scaled5 != null:
		push_error("FAIL mm=10 must not build _scaled5"); ok = false
	else:
		print("SAI_HANDOFF_STAY_SAI_AT_10_OK")

	# 2) mm=20 → Scaled agr=5＋V8 legacy 旗
	var sai_h20 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai_h20.handoff_enabled = true
	sai_h20.moves_made = 20
	var mh20: MangqiMove = sai_h20.choose_move(shb, MangqiPiece.ColorSide.RED)
	if mh20 == null or not sai_h20.last_handoff_diff5:
		push_error("FAIL mm=20 must DIFF5 got %s handoff=%s" % [str(mh20), sai_h20.last_handoff_diff5]); ok = false
	elif sai_h20.moves_made != 21:
		push_error("FAIL mm after20 want 21 got %d" % sai_h20.moves_made); ok = false
	elif sai_h20._scaled5 == null or not (sai_h20._scaled5 is MangqiScaledAi):
		push_error("FAIL mm=20 must hold MangqiScaledAi"); ok = false
	elif int((sai_h20._scaled5 as MangqiScaledAi).aggression) != 5:
		push_error("FAIL Scaled aggression want 5 got %s" % (sai_h20._scaled5 as MangqiScaledAi).aggression); ok = false
	elif not sai_h20._scaled5.omniscient or not sai_h20._scaled5.prefer_own_flip:
		push_error("FAIL want omni+prefer_own on handoff"); ok = false
	elif not sai_h20._scaled5.sai_v8_legacy:
		push_error("FAIL want sai_v8_legacy true"); ok = false
	else:
		print("SAI_HANDOFF_DIFF5_AT_20_OK")

	# 3) 選單未污染
	var sess_g := MangqiMatchSession.new()
	sess_g.start_match(MangqiMatchSession.AiLevel.MID, MangqiMatchSession.Mode.PVAI)
	var ai_g = sess_g.get("_ai")
	if ai_g == null or not (ai_g is MangqiMidAi):
		push_error("FAIL menu Grok/MID not MidAi"); ok = false
	else:
		print("GROK_STILL_MID_OK")
	var sess5 := MangqiMatchSession.new()
	sess5.start_match(MangqiMatchSession.AiLevel.DIFF5, MangqiMatchSession.Mode.PVAI)
	var ai5 = sess5.get("_ai")
	if ai5 == null or not (ai5 is MangqiScaledAi) or int((ai5 as MangqiScaledAi).aggression) != 5:
		push_error("FAIL menu DIFF5 not Scaled agr5"); ok = false
	elif (ai5 as MangqiScaledAi).sai_v8_legacy:
		push_error("FAIL menu DIFF5 must keep sai_v8_legacy false"); ok = false
	else:
		print("MENU_DIFF5_SCALED_OK")
	var sess_s := MangqiMatchSession.new()
	sess_s.start_match(MangqiMatchSession.AiLevel.SAI, MangqiMatchSession.Mode.PVAI)
	var ai_s = sess_s.get("_ai")
	if ai_s == null or not (ai_s is MangqiSaiAi):
		push_error("FAIL Sai session not SaiAi"); ok = false
	elif int(MangqiSaiAi.HANDOFF_MOVES) != 20:
		push_error("FAIL Sai HANDOFF_MOVES want 20"); ok = false
	else:
		print("SAI_SESSION_HANDOFF_20_OK")

	_finish(ok)

func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_SAI_HANDOFF_20_OK")
		quit(0)
	else:
		print("SMOKE_SAI_HANDOFF_20_FAIL")
		quit(1)
