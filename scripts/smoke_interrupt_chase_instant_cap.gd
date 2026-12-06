## Smoke: INTERRUPT_CHASE_INSTANT_CAP — 追中可立刻吃大子／正淨則改吃. SMOKE_INTERRUPT_CHASE_INSTANT_CAP_OK
## Docs/AI_PATCH_INTERRUPT_CHASE_INSTANT_CAP_20261105.md
extends SceneTree

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_INTERRUPT_CHASE_INSTANT_CAP_FAIL")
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

	# --- 0) 源碼標記：Sai／Scaled 有閘；ANY_CAP 仍綁 lead；Grok 未動 ---
	var sai_src: String = _read("res://scripts/ai/sai_ai.gd")
	var scaled_src: String = _read("res://scripts/ai/scaled_ai.gd")
	var grok_src: String = _read("res://scripts/ai/grok_ai.gd")
	var mid_src: String = _read("res://scripts/ai/mid_ai.gd")

	if sai_src.is_empty() or scaled_src.is_empty():
		push_error("FAIL missing ai sources"); ok = false
	else:
		for need in [
			"INTERRUPT_CHASE_INSTANT_CAP",
			"_interrupt_chase_instant_cap",
			"_try_chain_continue",
			"rule8_hunt_within_2",
		]:
			if need not in sai_src:
				push_error("FAIL sai missing %s" % need); ok = false
		var i_int_sai: int = sai_src.find("move = _interrupt_chase_instant_cap(board, side, legal)")
		var i_chain: int = sai_src.find("move = _try_chain_continue(board, side, legal)")
		var i_r8: int = sai_src.find("move = rule8_hunt_within_2(board, side, legal)")
		# 兩處 interrupt：鏈前＋rule8 前；至少鏈前須早於 chain，且存在 rule8 前的 interrupt
		if i_int_sai < 0 or i_chain < 0 or i_int_sai > i_chain:
			push_error("FAIL sai interrupt must precede chain continue"); ok = false
		else:
			print("SRC_SAI_INTERRUPT_BEFORE_CHAIN_OK")
		var i_int_r8: int = sai_src.find("# INTERRUPT_CHASE_INSTANT_CAP：rule8")
		if i_int_r8 < 0 or i_r8 < 0 or i_int_r8 > i_r8:
			push_error("FAIL sai interrupt must precede rule8"); ok = false
		else:
			print("SRC_SAI_INTERRUPT_BEFORE_RULE8_OK")

		for need2 in [
			"INTERRUPT_CHASE_INSTANT_CAP",
			"_interrupt_chase_instant_caps",
			"_diff5_aggro_v2_active",
			"_diff5_aggro_v2_any_revealed_caps",
			"_diff5_aggro_v2_kill_pressure_moves",
			"DIFF5_ANY_CAP_DURING_CHASE",
			"DIFF5_EAT_CHARIOT_BEFORE_CHASE",
			"DIFF5_AGGRO_V2",
		]:
			if need2 not in scaled_src:
				push_error("FAIL scaled missing %s" % need2); ok = false
		if "_diff5_any_cap_active" in scaled_src:
			push_error("FAIL must not reintroduce _diff5_any_cap_active"); ok = false
		else:
			print("SRC_NO_ANY_CAP_NO_LEAD_OK")
		var i_ic: int = scaled_src.find("_interrupt_chase_instant_caps(board, side, all_caps)")
		var i_kp: int = scaled_src.find("_diff5_aggro_v2_kill_pressure_moves(board, side, opp, pressure_quiet)")
		if i_ic < 0 or i_kp < 0 or i_ic > i_kp:
			push_error("FAIL interrupt caps must precede kill_pressure"); ok = false
		else:
			print("SRC_INTERRUPT_BEFORE_KILL_P_OK")
		var i_v2: int = scaled_src.find("func _diff5_aggro_v2_active")
		var v2chunk: String = scaled_src.substr(i_v2, 180) if i_v2 >= 0 else ""
		if "_diff5_revealed_material_lead" not in v2chunk:
			push_error("FAIL aggro_v2_active must still bind lead"); ok = false
		else:
			print("SRC_V2_STILL_BINDS_LEAD_OK")
		var i_gate: int = scaled_src.find("if _diff5_aggro_v2_active(board, side) and not gen_threat:")
		var i_any: int = scaled_src.find("_diff5_aggro_v2_any_revealed_caps(board, side, all_caps)")
		if i_gate < 0 or i_any < 0 or i_any < i_gate or i_any > i_kp:
			push_error("FAIL ANY_CAP must stay inside V2-active before kill_pressure"); ok = false
		else:
			print("SRC_ANY_CAP_STILL_INSIDE_V2_OK")
		# interrupt 閘本身不應綁 lead
		var i_fn: int = scaled_src.find("func _interrupt_chase_instant_caps")
		var fnchunk: String = scaled_src.substr(i_fn, 500) if i_fn >= 0 else ""
		if "_diff5_revealed_material_lead" in fnchunk:
			push_error("FAIL interrupt helper must not bind lead"); ok = false
		else:
			print("SRC_INTERRUPT_NO_LEAD_OK")
		print("SRC_MARKERS_OK")

	if "INTERRUPT_CHASE_INSTANT_CAP" in grok_src or "_interrupt_chase_instant" in grok_src:
		push_error("FAIL Grok polluted"); ok = false
	else:
		print("SRC_GROK_CLEAN_OK")
	if "INTERRUPT_CHASE_INSTANT_CAP" in mid_src:
		push_error("FAIL Mid polluted"); ok = false
	else:
		print("SRC_MID_CLEAN_OK")

	# --- (A) Sai：鏈追舊目標中，旁車可安全吃敵明馬（net>0）→ 改吃，不續追 ---
	MangqiPiece.reset_id_counter()
	var ba := MangqiBoard.new()
	ba.clear()
	var gen_a := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true)
	var chu_a := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true)
	var rchu_a := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var horse_a := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true)
	ba.set_piece(0, 1, gen_a)
	ba.set_piece(3, 1, chu_a)  # 鏈目標：將距 3，僅能逼近
	ba.set_piece(6, 1, rchu_a)
	ba.set_piece(6, 2, horse_a)  # 己車可吃；無鄰護
	ba.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	ba.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))

	var sai_a := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai_a.moves_made = 5
	sai_a._set_chain(
		MangqiSaiAi.CHAIN_R4_GEN_CHU, gen_a.id, chu_a.id, 0, 1, 3, 1
	)
	var legal_a: Array = MangqiAiEval.legal_moves(ba, MangqiPiece.ColorSide.RED)
	var cap_horse := MangqiMove.new(6, 1, 6, 2, false, true)
	var net_a: int = MangqiAiEval.net_trade(ba, cap_horse, MangqiPiece.ColorSide.RED)
	print("A_HORSE_NET=", net_a)
	if net_a <= 0:
		push_error("FAIL A need positive net horse cap got %d" % net_a); ok = false
	else:
		print("A_POS_NET_OK")

	var inter_a: MangqiMove = sai_a._interrupt_chase_instant_cap(ba, MangqiPiece.ColorSide.RED, legal_a)
	print("A_INTERRUPT=", _fmt(inter_a))
	if inter_a == null or int(inter_a.to_x) != 6 or int(inter_a.to_y) != 2:
		push_error("FAIL A interrupt must eat horse"); ok = false
	else:
		print("A_HELPER_EAT_HORSE_OK")

	var chase_a: MangqiMove = sai_a._try_chain_continue(ba, MangqiPiece.ColorSide.RED, legal_a)
	print("A_CHAIN_CONTINUE=", _fmt(chase_a))
	if chase_a == null or chase_a.is_capture:
		push_error("FAIL A chain should offer quiet approach (baseline stick)"); ok = false
	else:
		print("A_CHAIN_WOULD_STICK_OK")

	var pick_a: MangqiMove = sai_a.choose_move(ba, MangqiPiece.ColorSide.RED)
	print("A_CHOOSE=", _fmt(pick_a))
	if pick_a == null or pick_a.is_flip or int(pick_a.to_x) != 6 or int(pick_a.to_y) != 2:
		push_error("FAIL A choose must interrupt chase to eat horse got %s" % _fmt(pick_a)); ok = false
	else:
		print("A_SAI_CHAIN_INTERRUPT_OK")

	# --- (B) Scaled 無 lead：將可 kill_pressure 續追＋旁車可白吃敵馬 → 改吃 ---
	MangqiPiece.reset_id_counter()
	var bb := MangqiBoard.new()
	bb.clear()
	bb.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	bb.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	bb.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	bb.set_piece(4, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	bb.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	# Black extras → Red 無明棋領先
	bb.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	bb.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, true))
	bb.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, true))
	bb.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	bb.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))

	var ai_b := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai_b.moves_made = 25
	if ai_b._diff5_revealed_material_lead(bb, MangqiPiece.ColorSide.RED):
		push_error("FAIL B want NO revealed lead"); ok = false
	else:
		print("B_NO_LEAD_OK")
	if ai_b._diff5_aggro_v2_active(bb, MangqiPiece.ColorSide.RED):
		push_error("FAIL B V2 must be inactive without lead"); ok = false
	else:
		print("B_V2_INACTIVE_OK")

	var cap_b := MangqiMove.new(2, 1, 3, 1, false, true)
	var net_b: int = MangqiScaledAi._net_trade(bb, cap_b, MangqiPiece.ColorSide.RED)
	print("B_HORSE_NET=", net_b)
	if net_b <= 0:
		push_error("FAIL B need pos net got %d" % net_b); ok = false
	else:
		print("B_POS_NET_OK")

	var quiet_b := MangqiMove.new(5, 1, 4, 1, false, false)
	var kill_b: Array = ai_b._diff5_aggro_v2_kill_pressure_moves(
		bb, MangqiPiece.ColorSide.RED, MangqiPiece.ColorSide.BLACK, [quiet_b]
	)
	if kill_b.is_empty():
		push_error("FAIL B expected kill_pressure baseline"); ok = false
	else:
		print("B_KILL_PRESSURE_BASELINE_OK")

	var ic_b: Array = ai_b._interrupt_chase_instant_caps(bb, MangqiPiece.ColorSide.RED, [cap_b])
	if ic_b.size() != 1:
		push_error("FAIL B interrupt pool want 1 got %d" % ic_b.size()); ok = false
	else:
		print("B_INTERRUPT_POOL_OK")

	var eat_b := 0
	var chase_b := 0
	for i in 20:
		var rng := RandomNumberGenerator.new()
		rng.seed = 77000 + i * 13
		var a2 := MangqiScaledAi.new(rng, 5)
		a2.moves_made = 25
		var mv: MangqiMove = a2.choose_move(bb, MangqiPiece.ColorSide.RED)
		print("B_PICK i=%d %s" % [i, _fmt(mv)])
		if mv == null or mv.is_flip:
			push_error("FAIL B bad move"); ok = false
			continue
		if int(mv.to_x) == 3 and int(mv.to_y) == 1:
			var tgt: MangqiPiece = bb.get_piece(3, 1)
			if tgt != null and tgt.type == MangqiPiece.Type.HORSE:
				eat_b += 1
				continue
		if int(mv.from_x) == 5 and int(mv.from_y) == 1 and int(mv.to_x) == 4 and int(mv.to_y) == 1:
			chase_b += 1
	print("B_EAT_HITS=", eat_b, " CHASE_HITS=", chase_b)
	if eat_b < 18:
		push_error("FAIL B must prefer instant cap hits=%d" % eat_b); ok = false
	else:
		print("B_SCALED_NO_LEAD_INTERRUPT_OK")
	if chase_b > 0:
		push_error("FAIL B gen chase must not win"); ok = false
	else:
		print("B_NO_GEN_CHASE_OK")

	# --- (C) 禁長捉符號仍在；warn-once／AGGRO 標記仍在 ---
	if "SAI_MUST_BREAK_CHASE_STREAK" not in sai_src:
		push_error("FAIL sai chase break missing"); ok = false
	else:
		print("SRC_SAI_CHASE_BAN_OK")
	if "_diff5_aggro_v2_sticks_to_pursuit_target" not in scaled_src:
		push_error("FAIL scaled warn-once helper missing"); ok = false
	else:
		print("SRC_SCALED_WARN_ONCE_OK")

	if ok:
		print("SMOKE_INTERRUPT_CHASE_INSTANT_CAP_OK")
		quit(0)
	else:
		_fail("see errors above")
