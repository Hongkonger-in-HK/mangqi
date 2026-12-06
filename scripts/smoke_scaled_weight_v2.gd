## Smoke: Scaled 權重 V2（固定表＋兵六態＋major_lead／梯度）. SMOKE_SCALED_WEIGHT_V2_OK
## Docs/AI_PATCH_DIFF1_5_WEIGHT_REDESIGN_20261101.md
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	# 0) 勿污染共用 material_value
	if MangqiAiEval.material_value(MangqiPiece.Type.CHARIOT) != 78:
		push_error("FAIL AiEval CHARIOT changed"); ok = false
	if MangqiAiEval.material_value(MangqiPiece.Type.HORSE) != 66:
		push_error("FAIL AiEval HORSE changed"); ok = false
	if MangqiAiEval.material_value(MangqiPiece.Type.SOLDIER) != 18:
		push_error("FAIL AiEval SOLDIER changed"); ok = false
	if MangqiAiEval.GENERAL_VALUE != 10000:
		push_error("FAIL AiEval GENERAL"); ok = false
	else:
		print("AIEVAL_MATERIAL_UNCHANGED_OK")

	# 1) 固定表
	if MangqiScaledAi.V_GENERAL != 10000 or MangqiScaledAi.fixed_piece_value(MangqiPiece.Type.GENERAL) != 10000:
		push_error("FAIL V_GENERAL"); ok = false
	if MangqiScaledAi.V_CHARIOT != 9500 or MangqiScaledAi.fixed_piece_value(MangqiPiece.Type.CHARIOT) != 9500:
		push_error("FAIL V_CHARIOT"); ok = false
	if MangqiScaledAi.V_HORSE != 2000:
		push_error("FAIL V_HORSE"); ok = false
	if MangqiScaledAi.V_CANNON != 1800:
		push_error("FAIL V_CANNON"); ok = false
	if MangqiScaledAi.V_ADVISOR != 50:
		push_error("FAIL V_ADVISOR"); ok = false
	if MangqiScaledAi.V_ELEPHANT != 40:
		push_error("FAIL V_ELEPHANT"); ok = false
	else:
		print("SCALED_FIXED_TABLE_OK")

	# 2) 兵動態六態
	# 敵將死 → 10
	MangqiPiece.reset_id_counter()
	var b_dead_gen := MangqiBoard.new()
	b_dead_gen.clear()
	b_dead_gen.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b_dead_gen.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	# 無黑將
	var v_no_gen: int = MangqiScaledAi.scaled_piece_value(b_dead_gen, MangqiPiece.ColorSide.RED, MangqiPiece.Type.SOLDIER)
	if v_no_gen != 10:
		push_error("FAIL soldier vs dead opp gen want 10 got %d" % v_no_gen); ok = false
	else:
		print("SOLDIER_OPP_GEN_DEAD_OK v=", v_no_gen)

	# 敵將在＋己死兵 0..4
	var expect := {0: 45, 1: 400, 2: 900, 3: 1900, 4: 9750}
	for dead in expect.keys():
		MangqiPiece.reset_id_counter()
		var b := MangqiBoard.new()
		b.clear()
		b.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
		b.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
		var remain: int = 5 - int(dead)
		for i in remain:
			b.set_piece(i + 1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
		var got: int = MangqiScaledAi.scaled_piece_value(b, MangqiPiece.ColorSide.RED, MangqiPiece.Type.SOLDIER)
		var want: int = int(expect[dead])
		if got != want:
			push_error("FAIL soldier dead=%d want %d got %d" % [dead, want, got]); ok = false
		else:
			print("SOLDIER_DEAD_%d_OK v=%d" % [dead, got])

	# 估敵兵：用敵死兵數＋己將是否在
	MangqiPiece.reset_id_counter()
	var b_opp := MangqiBoard.new()
	b_opp.clear()
	b_opp.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b_opp.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	# 黑剩 2 兵 → dead_black=3 → 1900
	b_opp.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	b_opp.set_piece(5, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	var v_opp: int = MangqiScaledAi.scaled_piece_value(b_opp, MangqiPiece.ColorSide.BLACK, MangqiPiece.Type.SOLDIER)
	if v_opp != 1900:
		push_error("FAIL opp soldier dead3 want 1900 got %d" % v_opp); ok = false
	else:
		print("OPP_SOLDIER_VALUE_OK v=", v_opp)
	# 己將死時敵兵 → 10
	b_opp.set_piece(0, 0, null)
	var v_opp2: int = MangqiScaledAi.scaled_piece_value(b_opp, MangqiPiece.ColorSide.BLACK, MangqiPiece.Type.SOLDIER)
	if v_opp2 != 10:
		push_error("FAIL opp soldier when our gen dead want 10 got %d" % v_opp2); ok = false
	else:
		print("OPP_SOLDIER_OUR_GEN_DEAD_OK")

	# 3) major_lead 門檻／effective_aggression
	if MangqiScaledAi.effective_aggression(1, 0) != 1:
		push_error("FAIL eff 1+0"); ok = false
	if MangqiScaledAi.effective_aggression(1, 1) != 2:
		push_error("FAIL eff 1+1"); ok = false
	if MangqiScaledAi.effective_aggression(1, 2) != 3:
		push_error("FAIL eff 1+2"); ok = false
	if MangqiScaledAi.effective_aggression(4, 2) != 5:
		push_error("FAIL eff 4+2"); ok = false
	if MangqiScaledAi.effective_aggression(5, 2) != 5:
		push_error("FAIL eff clamp"); ok = false
	else:
		print("EFFECTIVE_AGGRESSION_OK")

	MangqiPiece.reset_id_counter()
	var bm := MangqiBoard.new()
	bm.clear()
	# Red: 明將+明車；Black: 僅明將 → lead=1
	bm.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	bm.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	bm.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	# 暗車不算
	bm.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, false))
	var lead1: int = MangqiScaledAi.major_lead(bm, MangqiPiece.ColorSide.RED)
	if lead1 != 1:
		push_error("FAIL major_lead want 1 got %d" % lead1); ok = false
	else:
		print("MAJOR_LEAD_1_OK")
	# 再給紅一明車 → majors 3 vs 1 → lead=2
	bm.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	var lead2: int = MangqiScaledAi.major_lead(bm, MangqiPiece.ColorSide.RED)
	if lead2 != 2:
		push_error("FAIL major_lead want 2 got %d" % lead2); ok = false
	else:
		print("MAJOR_LEAD_2_OK")

	# 4) 難度梯度鉤子：_min_net_to_eat 1>2>5
	var s := MangqiScaledAi.new(RandomNumberGenerator.new(), 1)
	var n1: int = s._min_net_to_eat(1, MangqiScaledAi.V_HORSE, 45)
	var n2: int = s._min_net_to_eat(2, MangqiScaledAi.V_HORSE, 45)
	var n5: int = s._min_net_to_eat(5, MangqiScaledAi.V_HORSE, 45)
	if not (n1 > n2 and n2 > n5):
		push_error("FAIL gradient min_net %d %d %d" % [n1, n2, n5]); ok = false
	else:
		print("DIFF_GRADIENT_MIN_NET_OK n1=", n1, " n2=", n2, " n5=", n5)
	var m1: float = s._miss_capture_rate(1)
	var m5: float = s._miss_capture_rate(5)
	if not (m1 > m5):
		push_error("FAIL miss rate 1 should > 5"); ok = false
	else:
		print("DIFF_GRADIENT_MISS_OK")

	# 5) DIFF3 走 Scaled 路徑（不建／不呼叫 Mid）；1–5 皆可選步
	var s3 := MangqiScaledAi.new(RandomNumberGenerator.new(), 3)
	MangqiPiece.reset_id_counter()
	var b0 := MangqiBoard.new()
	b0.clear()
	b0.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	b0.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b0.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	var m3: MangqiMove = s3.choose_move(b0, MangqiPiece.ColorSide.RED)
	if m3 == null:
		push_error("FAIL DIFF3 choose null"); ok = false
	var f3 := FileAccess.open("res://scripts/ai/scaled_ai.gd", FileAccess.READ)
	var src3: String = f3.get_as_text()
	f3.close()
	if "MangqiMidAi.new" in src3 or "var _mid" in src3 or "if aggression == 3:" in src3:
		push_error("FAIL DIFF3 still delegates Mid in source"); ok = false
	else:
		print("DIFF3_NO_MID_DELEGATE_OK")
	for agr in [1, 2, 3, 4, 5]:
		var sc := MangqiScaledAi.new(RandomNumberGenerator.new(), agr)
		var mv: MangqiMove = sc.choose_move(bm, MangqiPiece.ColorSide.RED)
		if mv == null:
			push_error("FAIL Scaled DIFF%d null" % agr); ok = false
	print("SCALED_CHOOSE_OK")

	# 6) LeadPress 仍關；原始碼無 lead_press 掛入
	if FileAccess.file_exists("res://scripts/ai/lead_press.gd"):
		push_error("FAIL lead_press.gd restored"); ok = false
	var f := FileAccess.open("res://scripts/ai/scaled_ai.gd", FileAccess.READ)
	var txt: String = f.get_as_text()
	f.close()
	if "MangqiLeadPress" in txt or "lead_press" in txt:
		push_error("FAIL scaled still hooks LeadPress"); ok = false
	else:
		print("NO_LEAD_PRESS_HOOK_OK")

	if ok:
		print("SMOKE_SCALED_WEIGHT_V2_OK")
		quit(0)
	else:
		print("SMOKE_SCALED_WEIGHT_V2_FAIL")
		quit(1)
