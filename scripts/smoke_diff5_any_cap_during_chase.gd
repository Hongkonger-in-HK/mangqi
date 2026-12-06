## Smoke: DIFF5_ANY_CAP_DURING_CHASE — 任一敵明子合法吃優先於將續追. SMOKE_DIFF5_ANY_CAP_DURING_CHASE_OK
## Docs/AI_PATCH_DIFF5_ANY_CAP_DURING_CHASE_20261105.md
## 擴充 EAT_CHARIOT_BEFORE_CHASE：不限車、不限追的那顆子。
extends SceneTree

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_DIFF5_ANY_CAP_DURING_CHASE_FAIL")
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

	# --- 0) 原始碼標記；Sai REWRITE_V2／Mid／Easy 未誤傷；長捉符號未動 ---
	var scaled_src: String = _read("res://scripts/ai/scaled_ai.gd")
	var sai_src: String = _read("res://scripts/ai/sai_ai.gd")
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
		var i_any: int = scaled_src.find("_diff5_aggro_v2_any_revealed_caps(board, side, all_caps)")
		var i_kp: int = scaled_src.find("_diff5_aggro_v2_kill_pressure_moves(board, side, opp, pressure_quiet)")
		if i_any < 0 or i_kp < 0 or i_any > i_kp:
			push_error("FAIL any_caps must be selected before kill_pressure in V2 block"); ok = false
		else:
			print("SRC_ORDER_ANY_BEFORE_KILL_P_OK")
		print("SRC_MARKERS_OK")

	if "DIFF5_ANY_CAP_DURING_CHASE" in sai_src or "_diff5_aggro_v2_any_revealed_caps" in sai_src:
		push_error("FAIL sai_ai polluted"); ok = false
	else:
		print("SRC_SAI_REWRITE_UNTOUCHED_OK")

	var mid_src: String = _read("res://scripts/ai/mid_ai.gd")
	var easy_src: String = _read("res://scripts/ai/easy_ai.gd")
	if "DIFF5_ANY_CAP_DURING_CHASE" in mid_src or "DIFF5_ANY_CAP_DURING_CHASE" in easy_src:
		push_error("FAIL Mid/Easy polluted"); ok = false
	else:
		print("SRC_MID_EASY_CLEAN_OK")

	# --- (a) 將追敵車＋己車旁可吃 → 己車吃（等值；吸收 EAT_CHARIOT）---
	MangqiPiece.reset_id_counter()
	var ba := MangqiBoard.new()
	ba.clear()
	ba.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	ba.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	ba.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	ba.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	ba.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	ba.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	ba.set_piece(0, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	ba.set_piece(0, 2, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	ba.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	ba.set_piece(1, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	ba.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	ba.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, true))

	var ai_a := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai_a.moves_made = 25
	if MangqiScaledAi.major_lead(ba, MangqiPiece.ColorSide.RED) != 0:
		push_error("FAIL A want major_lead=0"); ok = false
	else:
		print("A_SETUP_MAJOR_LEAD0_OK")
	if not ai_a._diff5_revealed_material_lead(ba, MangqiPiece.ColorSide.RED):
		push_error("FAIL A need revealed lead"); ok = false
	else:
		print("A_SETUP_REVEALED_LEAD_OK")
	if not ai_a._diff5_aggro_v2_active(ba, MangqiPiece.ColorSide.RED):
		push_error("FAIL A V2 inactive"); ok = false
	else:
		print("A_V2_ACTIVE_OK")

	var cap_ch := MangqiMove.new(2, 1, 3, 1, false, true)
	var net_a: int = MangqiScaledAi._net_trade(ba, cap_ch, MangqiPiece.ColorSide.RED)
	print("A_CHARIOT_TRADE_NET=", net_a)
	if net_a != 0:
		push_error("FAIL A need even chariot trade got %d" % net_a); ok = false
	else:
		print("A_EVEN_TRADE_OK")

	var quiet_a := MangqiMove.new(5, 1, 4, 1, false, false)
	var legal_a: Array = MangqiAiEval.legal_moves(ba, MangqiPiece.ColorSide.RED)
	var has_cap_a := false
	var has_press_a := false
	for m in legal_a:
		if m == null:
			continue
		if int(m.from_x) == 2 and int(m.from_y) == 1 and int(m.to_x) == 3 and int(m.to_y) == 1:
			has_cap_a = true
		if int(m.from_x) == 5 and int(m.from_y) == 1 and int(m.to_x) == 4 and int(m.to_y) == 1:
			has_press_a = true
	if not has_cap_a or not has_press_a:
		push_error("FAIL A legal missing cap/press"); ok = false
	else:
		print("A_LEGAL_CAP_AND_PRESS_OK")

	var pressure_a: Array = [quiet_a]
	var kill_a: Array = ai_a._diff5_aggro_v2_kill_pressure_moves(
		ba, MangqiPiece.ColorSide.RED, MangqiPiece.ColorSide.BLACK, pressure_a
	)
	if kill_a.is_empty():
		push_error("FAIL A expected kill_pressure"); ok = false
	else:
		print("A_KILL_PRESSURE_OK")

	var any_a: Array = ai_a._diff5_aggro_v2_any_revealed_caps(ba, MangqiPiece.ColorSide.RED, [cap_ch])
	var ch_a: Array = ai_a._diff5_aggro_v2_enemy_chariot_caps(ba, MangqiPiece.ColorSide.RED, [cap_ch])
	if any_a.size() != 1 or ch_a.size() != 1:
		push_error("FAIL A helper pools"); ok = false
	else:
		print("A_HELPER_ANY_AND_CH_OK")

	# 池序複本：舊序 kill；新序 any（吃車）
	var fav_empty: Array = []
	var old_a: String = "kill" if fav_empty.is_empty() and kill_a.size() > 0 else "other"
	var new_a: String = "any" if fav_empty.is_empty() and any_a.size() > 0 else "other"
	print("A_REPLICA_OLD=", old_a, " NEW=", new_a)
	if old_a != "kill" or new_a != "any":
		push_error("FAIL A replica order"); ok = false
	else:
		print("A_REPLICA_OK")

	var eat_a := 0
	var chase_a := 0
	for i in 20:
		var rng := RandomNumberGenerator.new()
		rng.seed = 52000 + i * 17
		var a2 := MangqiScaledAi.new(rng, 5)
		a2.moves_made = 25
		var mv: MangqiMove = a2.choose_move(ba, MangqiPiece.ColorSide.RED)
		print("A_PICK i=%d %s" % [i, _fmt(mv)])
		if mv == null or mv.is_flip:
			push_error("FAIL A bad move"); ok = false
			continue
		if int(mv.to_x) == 3 and int(mv.to_y) == 1:
			var tgt: MangqiPiece = ba.get_piece(3, 1)
			if tgt != null and tgt.type == MangqiPiece.Type.CHARIOT and tgt.color == MangqiPiece.ColorSide.BLACK:
				eat_a += 1
				continue
		if int(mv.from_x) == 5 and int(mv.from_y) == 1 and int(mv.to_x) == 4 and int(mv.to_y) == 1:
			chase_a += 1
	print("A_EAT_HITS=", eat_a, " CHASE_HITS=", chase_a)
	if eat_a < 18:
		push_error("FAIL A must prefer eat chariot hits=%d" % eat_a); ok = false
	else:
		print("A_EAT_CHARIOT_OK")
	if chase_a > 0:
		push_error("FAIL A gen chase must not win"); ok = false
	else:
		print("A_NO_GEN_CHASE_OK")

	# --- (b) 將追敵某子＋另己子可吃 → 另子吃（等值士換士；非壓力閑步續追）---
	# Red advisor (2,1) 吃 Black advisor (3,1)；Black general (3,0) 反吃 → net≈0
	# Red general (5,1)→(4,1) 鄰 Black chariot (4,2) → kill_pressure（將續壓；車非被吃目標）
	# majors 打平（各將+車）；Red 多馬炮兵 → 明棋領先（同 A）
	MangqiPiece.reset_id_counter()
	var bb := MangqiBoard.new()
	bb.clear()
	bb.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	bb.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	bb.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	bb.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	bb.set_piece(4, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	bb.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	bb.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	bb.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	bb.set_piece(0, 2, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	bb.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bb.set_piece(1, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	bb.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	bb.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, true))

	var ai_b := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai_b.moves_made = 25
	var lead_b: int = MangqiScaledAi.major_lead(bb, MangqiPiece.ColorSide.RED)
	print("B_MAJOR_LEAD=", lead_b)
	if lead_b != 0:
		push_error("FAIL B want major_lead=0 got %d" % lead_b); ok = false
	else:
		print("B_SETUP_MAJOR_LEAD0_OK")
	if not ai_b._diff5_revealed_material_lead(bb, MangqiPiece.ColorSide.RED):
		push_error("FAIL B need revealed lead own=%d opp=%d" % [
			ai_b._diff5_revealed_material(bb, MangqiPiece.ColorSide.RED),
			ai_b._diff5_revealed_material(bb, MangqiPiece.ColorSide.BLACK)
		]); ok = false
	else:
		print("B_SETUP_REVEALED_LEAD_OK own=", ai_b._diff5_revealed_material(bb, MangqiPiece.ColorSide.RED),
			" opp=", ai_b._diff5_revealed_material(bb, MangqiPiece.ColorSide.BLACK))
	if not ai_b._diff5_aggro_v2_active(bb, MangqiPiece.ColorSide.RED):
		push_error("FAIL B V2 inactive"); ok = false
	else:
		print("B_V2_ACTIVE_OK")

	var cap_ad := MangqiMove.new(2, 1, 3, 1, false, true)
	var net_b: int = MangqiScaledAi._net_trade(bb, cap_ad, MangqiPiece.ColorSide.RED)
	print("B_ADVISOR_TRADE_NET=", net_b)
	if net_b != 0:
		push_error("FAIL B need even advisor trade got %d" % net_b); ok = false
	else:
		print("B_EVEN_TRADE_OK")

	var quiet_b := MangqiMove.new(5, 1, 4, 1, false, false)
	var legal_b: Array = MangqiAiEval.legal_moves(bb, MangqiPiece.ColorSide.RED)
	var has_cap_b := false
	var has_press_b := false
	for m in legal_b:
		if m == null:
			continue
		if int(m.from_x) == 2 and int(m.from_y) == 1 and int(m.to_x) == 3 and int(m.to_y) == 1:
			has_cap_b = true
		if int(m.from_x) == 5 and int(m.from_y) == 1 and int(m.to_x) == 4 and int(m.to_y) == 1:
			has_press_b = true
	if not has_cap_b or not has_press_b:
		push_error("FAIL B legal missing cap/press"); ok = false
	else:
		print("B_LEGAL_CAP_AND_PRESS_OK")

	var pressure_b: Array = [quiet_b]
	var kill_b: Array = ai_b._diff5_aggro_v2_kill_pressure_moves(
		bb, MangqiPiece.ColorSide.RED, MangqiPiece.ColorSide.BLACK, pressure_b
	)
	print("B_KILL_P_SIZE=", kill_b.size())
	if kill_b.is_empty():
		push_error("FAIL B expected kill_pressure (gen vs enemy chariot)"); ok = false
	else:
		print("B_KILL_PRESSURE_OK")

	var any_b: Array = ai_b._diff5_aggro_v2_any_revealed_caps(bb, MangqiPiece.ColorSide.RED, [cap_ad])
	var ch_b: Array = ai_b._diff5_aggro_v2_enemy_chariot_caps(bb, MangqiPiece.ColorSide.RED, [cap_ad])
	if any_b.size() != 1:
		push_error("FAIL B any helper should tag advisor cap"); ok = false
	else:
		print("B_HELPER_ANY_OK")
	if ch_b.size() != 0:
		push_error("FAIL B chariot helper must NOT tag advisor"); ok = false
	else:
		print("B_HELPER_CH_EXCLUDES_ADVISOR_OK")

	var old_b: String = "kill" if kill_b.size() > 0 else "other"
	var new_b: String = "any" if any_b.size() > 0 else "other"
	print("B_REPLICA_OLD=", old_b, " NEW=", new_b)
	if old_b != "kill" or new_b != "any":
		push_error("FAIL B replica order"); ok = false
	else:
		print("B_REPLICA_OK")

	var eat_b := 0
	var chase_b := 0
	for i in 20:
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = 53000 + i * 19
		var a3 := MangqiScaledAi.new(rng2, 5)
		a3.moves_made = 25
		var mv2: MangqiMove = a3.choose_move(bb, MangqiPiece.ColorSide.RED)
		print("B_PICK i=%d %s" % [i, _fmt(mv2)])
		if mv2 == null or mv2.is_flip:
			push_error("FAIL B bad move"); ok = false
			continue
		if int(mv2.to_x) == 3 and int(mv2.to_y) == 1:
			var tgt2: MangqiPiece = bb.get_piece(3, 1)
			if tgt2 != null and tgt2.type == MangqiPiece.Type.ADVISOR and tgt2.color == MangqiPiece.ColorSide.BLACK:
				# 必須是旁士吃，不是將去吃（將在 5,1 吃不到 3,1）
				if int(mv2.from_x) == 2 and int(mv2.from_y) == 1:
					eat_b += 1
					continue
		if int(mv2.from_x) == 5 and int(mv2.from_y) == 1 and int(mv2.to_x) == 4 and int(mv2.to_y) == 1:
			chase_b += 1
	print("B_EAT_HITS=", eat_b, " CHASE_HITS=", chase_b)
	if eat_b < 18:
		push_error("FAIL B must prefer other-piece capture hits=%d" % eat_b); ok = false
	else:
		print("B_OTHER_PIECE_CAP_OK")
	if chase_b > 0:
		push_error("FAIL B pressure chase must not win"); ok = false
	else:
		print("B_NO_PRESSURE_CHASE_OK")

	# agr<5 不開 V2
	var ai3 := MangqiScaledAi.new(RandomNumberGenerator.new(), 3)
	ai3.moves_made = 25
	if ai3._diff5_aggro_v2_active(ba, MangqiPiece.ColorSide.RED):
		push_error("FAIL agr3 must not activate V2"); ok = false
	else:
		print("AGR3_NO_V2_OK")

	if ok:
		print("SMOKE_DIFF5_ANY_CAP_DURING_CHASE_OK")
		quit(0)
	else:
		print("SMOKE_DIFF5_ANY_CAP_DURING_CHASE_FAIL")
		quit(1)
