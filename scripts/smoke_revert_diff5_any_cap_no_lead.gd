## Smoke: REVERT_DIFF5_ANY_CAP_NO_LEAD — ANY_CAP 恢復綁 lead. SMOKE_REVERT_DIFF5_ANY_CAP_NO_LEAD_OK
## Docs/AI_PATCH_REVERT_DIFF5_ANY_CAP_NO_LEAD_20261105.md
extends SceneTree

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_REVERT_DIFF5_ANY_CAP_NO_LEAD_FAIL")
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
			"DIFF5_ANY_CAP_DURING_CHASE",
			"DIFF5_EAT_CHARIOT_BEFORE_CHASE",
			"_diff5_aggro_v2_any_revealed_caps",
			"_diff5_aggro_v2_enemy_chariot_caps",
			"_diff5_aggro_v2_active",
			"_diff5_aggro_v2_kill_pressure_moves",
			"DIFF5_AGGRO_V2",
		]:
			if need not in scaled_src:
				push_error("FAIL scaled missing %s" % need); ok = false
		if "_diff5_any_cap_active" in scaled_src:
			push_error("FAIL _diff5_any_cap_active must be removed"); ok = false
		else:
			print("SRC_NO_ANY_CAP_ACTIVE_OK")
		if "func _diff5_any_cap_active" in scaled_src:
			push_error("FAIL func _diff5_any_cap_active must be gone"); ok = false
		else:
			print("SRC_NO_NO_LEAD_FUNC_OK")
		var i_v2: int = scaled_src.find("func _diff5_aggro_v2_active")
		var v2chunk: String = scaled_src.substr(i_v2, 180) if i_v2 >= 0 else ""
		if "_diff5_revealed_material_lead" not in v2chunk:
			push_error("FAIL aggro_v2_active must bind lead"); ok = false
		else:
			print("SRC_V2_BINDS_LEAD_OK")
		# ANY_CAP call must sit inside the V2-active block (before kill_pressure)
		var i_gate: int = scaled_src.find("if _diff5_aggro_v2_active(board, side) and not gen_threat:")
		var i_any: int = scaled_src.find("_diff5_aggro_v2_any_revealed_caps(board, side, all_caps)")
		var i_kp: int = scaled_src.find("_diff5_aggro_v2_kill_pressure_moves(board, side, opp, pressure_quiet)")
		if i_gate < 0 or i_any < 0 or i_kp < 0 or i_any < i_gate or i_any > i_kp:
			push_error("FAIL any_caps must be inside V2-active block before kill_pressure"); ok = false
		else:
			print("SRC_ANY_CAP_INSIDE_V2_OK")
		print("SRC_MARKERS_OK")

	var sai_src: String = _read("res://scripts/ai/sai_ai.gd")
	if "_diff5_any_cap_active" in sai_src or "DIFF5_ANY_CAP_NO_LEAD" in sai_src:
		push_error("FAIL sai_ai polluted"); ok = false
	else:
		print("SRC_SAI_REWRITE_UNTOUCHED_OK")

	# --- 無領先：V2／ANY_CAP 皆不開；旁士可吃≠強制吃（相對 NO_LEAD）---
	MangqiPiece.reset_id_counter()
	var b := MangqiBoard.new()
	b.clear()
	b.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	b.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b.set_piece(4, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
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
		push_error("FAIL V2/ANY_CAP must be inactive without lead"); ok = false
	else:
		print("SETUP_V2_INACTIVE_WITHOUT_LEAD_OK")

	var cap_ad := MangqiMove.new(2, 1, 3, 1, false, true)
	var any_c: Array = ai._diff5_aggro_v2_any_revealed_caps(b, MangqiPiece.ColorSide.RED, [cap_ad])
	if any_c.size() != 1:
		push_error("FAIL helper any_caps still needed"); ok = false
	else:
		print("HELPER_ANY_OK")

	# 無領先：ANY_CAP 閘（＝V2）關閉即可；其他路徑仍可能旁吃，不強制禁吃
	print("NOLEAD_GATE_CLOSED_OK")

	# --- 有領先：ANY_CAP 仍優先旁子吃（將追＋旁士吃敵士）---
	MangqiPiece.reset_id_counter()
	var bl := MangqiBoard.new()
	bl.clear()
	bl.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	bl.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	bl.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	bl.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	bl.set_piece(4, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	bl.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	# Red extras → revealed lead
	bl.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	bl.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	bl.set_piece(0, 2, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	bl.set_piece(1, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))

	var ail := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ail.moves_made = 25
	if not ail._diff5_revealed_material_lead(bl, MangqiPiece.ColorSide.RED):
		push_error("FAIL want revealed lead"); ok = false
	else:
		print("SETUP_REVEALED_LEAD_OK")
	if not ail._diff5_aggro_v2_active(bl, MangqiPiece.ColorSide.RED):
		push_error("FAIL V2 must be active with lead"); ok = false
	else:
		print("SETUP_V2_ACTIVE_WITH_LEAD_OK")

	var quiet := MangqiMove.new(5, 1, 4, 1, false, false)
	var kill_p: Array = ail._diff5_aggro_v2_kill_pressure_moves(
		bl, MangqiPiece.ColorSide.RED, MangqiPiece.ColorSide.BLACK, [quiet]
	)
	print("KILL_P_SIZE=", kill_p.size())
	if kill_p.is_empty():
		push_error("FAIL expected kill_pressure temptation with lead"); ok = false
	else:
		print("KILL_PRESSURE_TEMPT_OK")

	var eat_l := 0
	var chase_l := 0
	for i in 20:
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = 61000 + i * 29
		var a3 := MangqiScaledAi.new(rng2, 5)
		a3.moves_made = 25
		var mv2: MangqiMove = a3.choose_move(bl, MangqiPiece.ColorSide.RED)
		print("LEAD_PICK i=%d %s" % [i, _fmt(mv2)])
		if mv2 == null or mv2.is_flip:
			push_error("FAIL bad lead move"); ok = false
			continue
		if int(mv2.from_x) == 2 and int(mv2.from_y) == 1 and int(mv2.to_x) == 3 and int(mv2.to_y) == 1:
			eat_l += 1
		elif int(mv2.from_x) == 5 and int(mv2.from_y) == 1 and int(mv2.to_x) == 4 and int(mv2.to_y) == 1:
			chase_l += 1
	print("LEAD_EAT_HITS=", eat_l, " CHASE_HITS=", chase_l)
	if eat_l < 18:
		push_error("FAIL with lead ANY_CAP must prefer side-cap hits=%d" % eat_l); ok = false
	else:
		print("LEAD_SIDE_CAP_OK")
	if chase_l > 0:
		push_error("FAIL pressure chase must not beat ANY_CAP with lead"); ok = false
	else:
		print("LEAD_NO_PRESSURE_CHASE_OK")

	if ok:
		print("SMOKE_REVERT_DIFF5_ANY_CAP_NO_LEAD_OK")
		quit(0)
	else:
		print("SMOKE_REVERT_DIFF5_ANY_CAP_NO_LEAD_FAIL")
		quit(1)
