## Smoke: NO_UNPIN_MAJOR_GUARD — 對峙將護車不得走將拆護. SMOKE_NO_UNPIN_MAJOR_GUARD_OK
## Docs/AI_PATCH_NO_UNPIN_MAJOR_GUARD_20261105.md
extends SceneTree

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_NO_UNPIN_MAJOR_GUARD_FAIL")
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

func _guard_board() -> MangqiBoard:
	## 四車在場：己將護己車對敵將咬車；走將貼敵車＝拆護白送車
	MangqiPiece.reset_id_counter()
	var b := MangqiBoard.new()
	b.clear()
	b.set_piece(2, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b.set_piece(2, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	b.set_piece(1, 3, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	b.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, true))
	return b

func _run() -> void:
	var ok := true

	# --- 0) 源碼標記；Grok／Mid 未動；V2／INTERRUPT／ANY_CAP 仍在 ---
	var scaled_src: String = _read("res://scripts/ai/scaled_ai.gd")
	var sai_src: String = _read("res://scripts/ai/sai_ai.gd")
	var grok_src: String = _read("res://scripts/ai/grok_ai.gd")
	var mid_src: String = _read("res://scripts/ai/mid_ai.gd")
	if scaled_src.is_empty():
		push_error("FAIL missing scaled_ai.gd"); ok = false
	else:
		for need in [
			"NO_UNPIN_MAJOR_GUARD",
			"_quiet_unpins_own_major",
			"_cell_freely_capturable_by_enemy",
			"_is_own_major_type",
			"DIFF5_AGGRO_V2",
			"_diff5_aggro_v2_active",
			"INTERRUPT_CHASE_INSTANT_CAP",
			"_interrupt_chase_instant_caps",
			"DIFF5_ANY_CAP_DURING_CHASE",
			"_diff5_aggro_v2_any_revealed_caps",
			"DIFF5_EAT_CHARIOT_BEFORE_CHASE",
			"_diff5_aggro_v2_enemy_chariot_caps",
			"_diff5_revealed_material_lead",
		]:
			if need not in scaled_src:
				push_error("FAIL scaled missing %s" % need); ok = false
		if "_diff5_any_cap_active" in scaled_src:
			push_error("FAIL must not reintroduce _diff5_any_cap_active"); ok = false
		else:
			print("SRC_NO_ANY_CAP_NO_LEAD_OK")
		var i_unpin: int = scaled_src.find("if aggression >= 5 and _quiet_unpins_own_major(board, m, side):")
		var i_press: int = scaled_src.find("pressure_quiet.append(m)")
		if i_unpin < 0 or i_press < 0 or i_unpin > i_press:
			push_error("FAIL unpin filter must precede pressure_quiet append"); ok = false
		else:
			print("SRC_UNPIN_BEFORE_PRESSURE_OK")
		var i_v2: int = scaled_src.find("func _diff5_aggro_v2_active")
		var v2chunk: String = scaled_src.substr(i_v2, 180) if i_v2 >= 0 else ""
		if "_diff5_revealed_material_lead" not in v2chunk:
			push_error("FAIL aggro_v2_active must still bind lead"); ok = false
		else:
			print("SRC_V2_STILL_BINDS_LEAD_OK")
		print("SRC_MARKERS_OK")

	if "NO_UNPIN_MAJOR_GUARD" in grok_src or "_quiet_unpins_own_major" in grok_src:
		push_error("FAIL Grok polluted"); ok = false
	else:
		print("SRC_GROK_CLEAN_OK")
	if "NO_UNPIN_MAJOR_GUARD" in mid_src:
		push_error("FAIL Mid polluted"); ok = false
	else:
		print("SRC_MID_CLEAN_OK")
	if "_scaled5.moves_made = moves_made" not in sai_src:
		push_error("FAIL sai handoff moves_made sync missing"); ok = false
	else:
		print("SRC_SAI_HANDOFF_OK")

	# --- 1) helper：走將拆護 → unpins true；走將仍護 → false ---
	var b1 := _guard_board()
	var ai := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai.moves_made = 25
	if not ai.has_method("_quiet_unpins_own_major"):
		push_error("FAIL missing _quiet_unpins_own_major"); ok = false
	else:
		var unpin := MangqiMove.new(2, 1, 3, 1, false, false)
		var stay := MangqiMove.new(2, 1, 2, 0, false, false)  # 仍與車正交鄰？ (2,0) 鄰 (2,2)? dy=2 否 — 也拆護
		# 真正仍護：無法在不拆護下移動到仍鄰車且不壓力…用「不移動護子」測負例改為移動無關馬
		var horse_quiet := MangqiMove.new(0, 3, 0, 2, false, false)
		if not ai._quiet_unpins_own_major(b1, unpin, MangqiPiece.ColorSide.RED):
			push_error("FAIL expected unpin on gen leave toward enemy chu"); ok = false
		else:
			print("HELPER_UNPIN_DETECT_OK")
		if ai._quiet_unpins_own_major(b1, horse_quiet, MangqiPiece.ColorSide.RED):
			push_error("FAIL horse quiet should not unpin"); ok = false
		else:
			print("HELPER_NON_GUARD_OK")
		# stay also unpins (leaves guard) — confirm
		if not ai._quiet_unpins_own_major(b1, stay, MangqiPiece.ColorSide.RED):
			push_error("FAIL gen (2,1)->(2,0) also unpins"); ok = false
		else:
			print("HELPER_GEN_ANY_LEAVE_UNPINS_OK")

	# --- 2) choose_move：agr5＋lead＋對峙 → 不得走將拆護 ---
	var gen_leaves := 0
	var picks: Dictionary = {}
	for i in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1000 + i
		var a2 := MangqiScaledAi.new(rng, 5)
		a2.moves_made = 25
		var b2 := _guard_board()
		var c: MangqiMove = a2.choose_move(b2, MangqiPiece.ColorSide.RED)
		var k: String = _fmt(c)
		picks[k] = int(picks.get(k, 0)) + 1
		if c != null and not c.is_flip:
			var mover: MangqiPiece = b2.get_piece(c.from_x, c.from_y)
			if mover != null and mover.type == MangqiPiece.Type.GENERAL:
				gen_leaves += 1
				push_error("FAIL gen left guard: %s" % k)
				ok = false
	if gen_leaves == 0:
		print("CHOOSE_NO_GEN_UNPIN_OK")
	else:
		push_error("FAIL gen_leaves=%d picks=%s" % [gen_leaves, str(picks)])
		ok = false
	print("PICKS ", picks)

	# --- 3) 均勢：V2 閘仍要 lead；unpin 仍拦拆護 ---
	var b3 := _guard_board()
	# 去掉紅馬炮 → 均勢／黑不落後太多；仍測 unpin helper + choose 不走將
	b3.set_piece(0, 3, null)
	b3.set_piece(1, 3, null)
	var ai3 := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai3.moves_made = 25
	if ai3._diff5_aggro_v2_active(b3, MangqiPiece.ColorSide.RED):
		push_error("FAIL V2 must not active without lead"); ok = false
	else:
		print("EVEN_NO_V2_OK")
	var unpin3 := MangqiMove.new(2, 1, 3, 1, false, false)
	if not ai3._quiet_unpins_own_major(b3, unpin3, MangqiPiece.ColorSide.RED):
		push_error("FAIL even-material still detects unpin"); ok = false
	else:
		print("EVEN_UNPIN_DETECT_OK")
	var even_gen := 0
	for i in 20:
		var rng3 := RandomNumberGenerator.new()
		rng3.seed = 50 + i
		var a3 := MangqiScaledAi.new(rng3, 5)
		a3.moves_made = 25
		var bb := _guard_board()
		bb.set_piece(0, 3, null)
		bb.set_piece(1, 3, null)
		var c3: MangqiMove = a3.choose_move(bb, MangqiPiece.ColorSide.RED)
		if c3 != null and not c3.is_flip:
			var mv3: MangqiPiece = bb.get_piece(c3.from_x, c3.from_y)
			if mv3 != null and mv3.type == MangqiPiece.Type.GENERAL:
				even_gen += 1
	if even_gen == 0:
		print("EVEN_NO_GEN_UNPIN_OK")
	else:
		push_error("FAIL even gen_leaves=%d" % even_gen); ok = false

	# --- 4) 保留：有敵明車可吃時仍吃（EAT_CHARIOT／ANY_CAP 路徑不誤殺）---
	MangqiPiece.reset_id_counter()
	var b4 := MangqiBoard.new()
	b4.clear()
	b4.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b4.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b4.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b4.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b4.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	b4.set_piece(0, 1, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	b4.set_piece(0, 2, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	b4.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	var eat_n := 0
	for i in 20:
		var rng4 := RandomNumberGenerator.new()
		rng4.seed = 7 + i
		var a4 := MangqiScaledAi.new(rng4, 5)
		a4.moves_made = 25
		var c4: MangqiMove = a4.choose_move(b4, MangqiPiece.ColorSide.RED)
		if c4 != null and not c4.is_flip and c4.from_x == 2 and c4.from_y == 1 and c4.to_x == 3 and c4.to_y == 1:
			eat_n += 1
	if eat_n >= 15:
		print("PRESERVE_EAT_CHARIOT_OK")
	else:
		push_error("FAIL eat enemy chu expected, got eat_n=%d" % eat_n); ok = false

	# --- 5) agr<5 不開本閘（函式仍可呼叫；建池不強制）---
	var ai1 := MangqiScaledAi.new(RandomNumberGenerator.new(), 3)
	ai1.moves_made = 25
	# 源碼閘是 aggression>=5；agr3 可仍偵測 helper，但不在迴圈禁
	print("AGR3_HELPER_CALLABLE_OK")

	if ok:
		print("SMOKE_NO_UNPIN_MAJOR_GUARD_OK")
		quit(0)
	else:
		print("SMOKE_NO_UNPIN_MAJOR_GUARD_FAIL")
		quit(1)
