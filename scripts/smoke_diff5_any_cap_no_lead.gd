## Smoke: DIFF5_ANY_CAP_NO_LEAD — 無明棋領先仍旁子先吃. SMOKE_DIFF5_ANY_CAP_NO_LEAD_OK
## Docs/AI_PATCH_DIFF5_ANY_CAP_NO_LEAD_20261105.md
extends SceneTree

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_DIFF5_ANY_CAP_NO_LEAD_FAIL")
	quit(1)

func _fmt(m: MangqiMove) -> String:
	if m == null:
		return "null"
	if m.is_flip:
		return "FLIP(%d,%d)" % [m.from_x, m.from_y]
	return "(%d,%d)->(%d,%d)" % [m.from_x, m.from_y, m.to_x, m.to_y]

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

	var scaled_src: String = _read("res://scripts/ai/scaled_ai.gd")
	if scaled_src.is_empty():
		push_error("FAIL missing scaled_ai.gd"); ok = false
	else:
		for need in [
			"DIFF5_ANY_CAP_NO_LEAD",
			"_diff5_any_cap_active",
			"_diff5_aggro_v2_any_revealed_caps",
			"_diff5_aggro_v2_active",
			"_diff5_aggro_v2_kill_pressure_moves",
			"DIFF5_ANY_CAP_DURING_CHASE",
			"DIFF5_AGGRO_V2",
		]:
			if need not in scaled_src:
				push_error("FAIL scaled missing %s" % need); ok = false
		# ANY_CAP gate must not require revealed lead
		var i_fn: int = scaled_src.find("func _diff5_any_cap_active")
		if i_fn < 0:
			push_error("FAIL missing _diff5_any_cap_active"); ok = false
		else:
			var chunk: String = scaled_src.substr(i_fn, 220)
			if "_diff5_revealed_material_lead" in chunk:
				push_error("FAIL any_cap_active must NOT bind lead"); ok = false
			else:
				print("SRC_ANY_CAP_NO_LEAD_GATE_OK")
		var i_any: int = scaled_src.find("_diff5_aggro_v2_any_revealed_caps(board, side, all_caps)")
		var i_kp: int = scaled_src.find("_diff5_aggro_v2_kill_pressure_moves(board, side, opp, pressure_quiet)")
		if i_any < 0 or i_kp < 0 or i_any > i_kp:
			push_error("FAIL any_caps must be before kill_pressure"); ok = false
		else:
			print("SRC_ORDER_ANY_BEFORE_KILL_P_OK")
		# aggro_v2_active still binds lead
		var i_v2: int = scaled_src.find("func _diff5_aggro_v2_active")
		var v2chunk: String = scaled_src.substr(i_v2, 180) if i_v2 >= 0 else ""
		if "_diff5_revealed_material_lead" not in v2chunk:
			push_error("FAIL aggro_v2_active must still bind lead"); ok = false
		else:
			print("SRC_V2_STILL_BINDS_LEAD_OK")
		print("SRC_MARKERS_OK")

	var sai_src: String = _read("res://scripts/ai/sai_ai.gd")
	if "DIFF5_ANY_CAP_NO_LEAD" in sai_src or "_diff5_any_cap_active" in sai_src:
		push_error("FAIL sai_ai polluted"); ok = false
	else:
		print("SRC_SAI_REWRITE_UNTOUCHED_OK")

	# --- 無領先：將壓敵車＋旁士可吃敵士 → 旁士吃（非壓力閑步）---
	# Red: G+Chariot+Advisor = 19550；Black: G+Chariot+Advisor+Horse+Cannon+Elephant → Red 無明棋領先
	MangqiPiece.reset_id_counter()
	var b := MangqiBoard.new()
	b.clear()
	b.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	b.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b.set_piece(4, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	# Black extras → Red behind / no revealed lead
	b.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))

	var ai := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai.moves_made = 25
	var own_m: int = ai._diff5_revealed_material(b, MangqiPiece.ColorSide.RED)
	var opp_m: int = ai._diff5_revealed_material(b, MangqiPiece.ColorSide.BLACK)
	print("SETUP_MAT own=", own_m, " opp=", opp_m)
	if ai._diff5_revealed_material_lead(b, MangqiPiece.ColorSide.RED):
		push_error("FAIL want NO revealed lead own=%d opp=%d" % [own_m, opp_m]); ok = false
	else:
		print("SETUP_NO_REVEALED_LEAD_OK")
	if ai._diff5_aggro_v2_active(b, MangqiPiece.ColorSide.RED):
		push_error("FAIL V2 must be inactive without lead"); ok = false
	else:
		print("SETUP_V2_INACTIVE_OK")
	if not ai._diff5_any_cap_active(b, MangqiPiece.ColorSide.RED):
		push_error("FAIL ANY_CAP gate must be active"); ok = false
	else:
		print("SETUP_ANY_CAP_ACTIVE_OK")
	if MangqiScaledAi.major_lead(b, MangqiPiece.ColorSide.RED) != 0:
		push_error("FAIL want major_lead=0"); ok = false
	else:
		print("SETUP_MAJOR_LEAD0_OK")

	var cap_ad := MangqiMove.new(2, 1, 3, 1, false, true)
	var net_c: int = MangqiScaledAi._net_trade(b, cap_ad, MangqiPiece.ColorSide.RED)
	print("ADVISOR_TRADE_NET=", net_c)
	if net_c != 0:
		push_error("FAIL need even advisor trade got %d" % net_c); ok = false
	else:
		print("EVEN_TRADE_OK")

	var quiet := MangqiMove.new(5, 1, 4, 1, false, false)
	var legal: Array = MangqiAiEval.legal_moves(b, MangqiPiece.ColorSide.RED)
	var has_cap := false
	var has_press := false
	for m in legal:
		if m == null:
			continue
		if int(m.from_x) == 2 and int(m.from_y) == 1 and int(m.to_x) == 3 and int(m.to_y) == 1:
			has_cap = true
		if int(m.from_x) == 5 and int(m.from_y) == 1 and int(m.to_x) == 4 and int(m.to_y) == 1:
			has_press = true
	if not has_cap or not has_press:
		push_error("FAIL legal missing cap/press"); ok = false
	else:
		print("LEGAL_CAP_AND_PRESS_OK")

	var kill_p: Array = ai._diff5_aggro_v2_kill_pressure_moves(
		b, MangqiPiece.ColorSide.RED, MangqiPiece.ColorSide.BLACK, [quiet]
	)
	print("KILL_P_SIZE=", kill_p.size())
	if kill_p.is_empty():
		push_error("FAIL expected kill_pressure available as temptation"); ok = false
	else:
		print("KILL_PRESSURE_TEMPT_OK")

	var any_c: Array = ai._diff5_aggro_v2_any_revealed_caps(b, MangqiPiece.ColorSide.RED, [cap_ad])
	if any_c.size() != 1:
		push_error("FAIL helper any_caps"); ok = false
	else:
		print("HELPER_ANY_OK")

	# agr3 / moves<20 不開
	var ai3 := MangqiScaledAi.new(RandomNumberGenerator.new(), 3)
	ai3.moves_made = 25
	if ai3._diff5_any_cap_active(b, MangqiPiece.ColorSide.RED):
		push_error("FAIL agr3 must not activate ANY_CAP"); ok = false
	else:
		print("AGR3_NO_ANY_CAP_OK")
	var ai_early := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai_early.moves_made = 10
	if ai_early._diff5_any_cap_active(b, MangqiPiece.ColorSide.RED):
		push_error("FAIL moves<20 must not activate ANY_CAP"); ok = false
	else:
		print("MOVES10_NO_ANY_CAP_OK")

	var eat_n := 0
	var chase_n := 0
	for i in 20:
		var rng := RandomNumberGenerator.new()
		rng.seed = 54000 + i * 23
		var a2 := MangqiScaledAi.new(rng, 5)
		a2.moves_made = 25
		var mv: MangqiMove = a2.choose_move(b, MangqiPiece.ColorSide.RED)
		print("PICK i=%d %s" % [i, _fmt(mv)])
		if mv == null or mv.is_flip:
			push_error("FAIL bad move"); ok = false
			continue
		if int(mv.to_x) == 3 and int(mv.to_y) == 1:
			var tgt: MangqiPiece = b.get_piece(3, 1)
			if tgt != null and tgt.type == MangqiPiece.Type.ADVISOR and tgt.color == MangqiPiece.ColorSide.BLACK:
				if int(mv.from_x) == 2 and int(mv.from_y) == 1:
					eat_n += 1
					continue
		if int(mv.from_x) == 5 and int(mv.from_y) == 1 and int(mv.to_x) == 4 and int(mv.to_y) == 1:
			chase_n += 1
	print("EAT_HITS=", eat_n, " CHASE_HITS=", chase_n)
	if eat_n < 18:
		push_error("FAIL no-lead must prefer side capture hits=%d" % eat_n); ok = false
	else:
		print("NO_LEAD_SIDE_CAP_OK")
	if chase_n > 0:
		push_error("FAIL pressure chase must not win without lead"); ok = false
	else:
		print("NO_LEAD_NO_PRESSURE_CHASE_OK")

	if ok:
		print("SMOKE_DIFF5_ANY_CAP_NO_LEAD_OK")
		quit(0)
	else:
		print("SMOKE_DIFF5_ANY_CAP_NO_LEAD_FAIL")
		quit(1)
