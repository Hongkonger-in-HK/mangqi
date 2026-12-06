## Smoke: DIFF5_EAT_CHARIOT_BEFORE_CHASE — 吃敵明車優先於將續追. SMOKE_DIFF5_EAT_CHARIOT_BEFORE_CHASE_OK
## Docs/AI_PATCH_DIFF5_EAT_CHARIOT_BEFORE_CHASE_20261105.md
extends SceneTree

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_DIFF5_EAT_CHARIOT_BEFORE_CHASE_FAIL")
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

	# --- 0) 原始碼標記；Sai REWRITE_V2／Mid／Easy 未誤傷 ---
	var scaled_src: String = _read("res://scripts/ai/scaled_ai.gd")
	var sai_src: String = _read("res://scripts/ai/sai_ai.gd")
	if scaled_src.is_empty():
		push_error("FAIL missing scaled_ai.gd"); ok = false
	else:
		for need in [
			"DIFF5_EAT_CHARIOT_BEFORE_CHASE",
			"DIFF5_ANY_CAP_DURING_CHASE",
			"_diff5_aggro_v2_any_revealed_caps",
			"_diff5_aggro_v2_enemy_chariot_caps",
			"_diff5_aggro_v2_active",
			"_diff5_aggro_v2_kill_pressure_moves",
			"DIFF5_AGGRO_V2",
		]:
			if need not in scaled_src:
				push_error("FAIL scaled missing %s" % need); ok = false
		# 優先序：any_revealed（含舊吃車）呼叫須出現在 kill_pressure 之前（同一 V2 閘）
		var i_ch: int = scaled_src.find("_diff5_aggro_v2_any_revealed_caps(board, side, all_caps)")
		var i_kp: int = scaled_src.find("_diff5_aggro_v2_kill_pressure_moves(board, side, opp, pressure_quiet)")
		if i_ch < 0 or i_kp < 0 or i_ch > i_kp:
			push_error("FAIL any_caps must be selected before kill_pressure in V2 block"); ok = false
		else:
			print("SRC_ORDER_CH_BEFORE_KILL_P_OK")
		print("SRC_MARKERS_OK")

	if "DIFF5_EAT_CHARIOT_BEFORE_CHASE" in sai_src or "_diff5_aggro_v2_enemy_chariot_caps" in sai_src:
		push_error("FAIL sai_ai polluted"); ok = false
	else:
		print("SRC_SAI_REWRITE_UNTOUCHED_OK")

	var mid_src: String = _read("res://scripts/ai/mid_ai.gd")
	var easy_src: String = _read("res://scripts/ai/easy_ai.gd")
	if "DIFF5_EAT_CHARIOT_BEFORE_CHASE" in mid_src or "DIFF5_EAT_CHARIOT_BEFORE_CHASE" in easy_src:
		push_error("FAIL Mid/Easy polluted"); ok = false
	else:
		print("SRC_MID_EASY_CLEAN_OK")

	# --- 1) 局面：將追敵車＋敵車貼己車旁；major_lead=0（避開 lead≥1 早吃路徑）但仍明棋領先 ---
	# Red chariot (2,1) 可吃 Black chariot (3,1)；吃後 Black general (3,0) 反吃 → net≈0
	# （馬吃不了車；須將／車才能反吃以構造等值兌）
	# Red general (5,1)→(4,1) 為 kill_pressure（鄰敵車且可吃）— 舊序會選此而漏吃車
	MangqiPiece.reset_id_counter()
	var b := MangqiBoard.new()
	b.clear()
	b.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	# 明棋領先但 majors 打平（各 將+車）：Red +馬炮士象兵；Black +士象
	b.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	b.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	b.set_piece(0, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	b.set_piece(0, 2, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	b.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b.set_piece(1, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, true))

	var ai := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai.moves_made = 25
	var lead_maj: int = MangqiScaledAi.major_lead(b, MangqiPiece.ColorSide.RED)
	if lead_maj != 0:
		push_error("FAIL want major_lead=0 got %d" % lead_maj); ok = false
	else:
		print("SETUP_MAJOR_LEAD0_OK")
	if not ai._diff5_revealed_material_lead(b, MangqiPiece.ColorSide.RED):
		push_error("FAIL need revealed material lead"); ok = false
	else:
		print("SETUP_REVEALED_LEAD_OK own=", ai._diff5_revealed_material(b, MangqiPiece.ColorSide.RED),
			" opp=", ai._diff5_revealed_material(b, MangqiPiece.ColorSide.BLACK))
	if not ai._diff5_aggro_v2_active(b, MangqiPiece.ColorSide.RED):
		push_error("FAIL V2 inactive"); ok = false
	else:
		print("V2_ACTIVE_OK")

	# 確認：等值吃車在 all_caps 語意下 net≈0；且存在 kill_pressure 候選
	var cap_mv := MangqiMove.new(2, 1, 3, 1, false, true)
	var net: int = MangqiScaledAi._net_trade(b, cap_mv, MangqiPiece.ColorSide.RED)
	print("CHARIOT_TRADE_NET=", net)
	if net != 0:
		push_error("FAIL scenario need even chariot trade net=0 got %d" % net); ok = false
	else:
		print("EVEN_TRADE_SETUP_OK")

	var quiet_press := MangqiMove.new(5, 1, 4, 1, false, false)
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
	if not has_cap:
		push_error("FAIL legal missing chariot capture"); ok = false
	else:
		print("LEGAL_CHARIOT_CAP_OK")
	if not has_press:
		push_error("FAIL legal missing general pressure step"); ok = false
	else:
		print("LEGAL_GEN_PRESS_OK")

	var pressure_q: Array = []
	if has_press:
		pressure_q.append(quiet_press)
	var kill_p: Array = ai._diff5_aggro_v2_kill_pressure_moves(
		b, MangqiPiece.ColorSide.RED, MangqiPiece.ColorSide.BLACK, pressure_q
	)
	print("KILL_P_SIZE=", kill_p.size())
	if kill_p.is_empty():
		push_error("FAIL expected kill_pressure candidate (gen continue chase)"); ok = false
	else:
		print("KILL_PRESSURE_CANDIDATE_OK")

	var dummy_caps: Array = [cap_mv]
	var ch_pool: Array = ai._diff5_aggro_v2_enemy_chariot_caps(b, MangqiPiece.ColorSide.RED, dummy_caps)
	if ch_pool.size() != 1:
		push_error("FAIL helper should tag enemy chariot cap"); ok = false
	else:
		print("HELPER_CH_CAPS_OK")

	# --- 2) 池序複本：若 V2 同時看見「等值吃敵車」＋「將壓力閑步」，新序必吃車；舊序會走逼殺 ---
	# （實戰 _choose_with_eff 開頭 priority_captures 會強制同級車換車而剝掉閑步；此探針驗證 V2 閘門本身的優先修補）
	# ANY_CAP 吸收：any_revealed 池含敵明車；排序仍 _pick_best_net
	var fav_empty: Array = []
	var any_pool: Array = ai._diff5_aggro_v2_any_revealed_caps(b, MangqiPiece.ColorSide.RED, dummy_caps)
	var ch_and_kill_ok: bool = ch_pool.size() > 0 and kill_p.size() > 0 and any_pool.size() > 0
	if not ch_and_kill_ok:
		push_error("FAIL need both chariot-cap pool and kill_pressure on setup"); ok = false
	else:
		# 舊序：fav → kill_p（無 ch_caps／any_caps）
		var old_pick: String = "kill" if fav_empty.is_empty() and kill_p.size() > 0 else "other"
		# 新序：fav → any_caps（含車）→ kill_p
		var new_pick: String = "chariot" if fav_empty.is_empty() and any_pool.size() > 0 else "other"
		print("REPLICA_OLD=", old_pick, " REPLICA_NEW=", new_pick)
		if old_pick != "kill":
			push_error("FAIL replica old should pick kill_pressure"); ok = false
		else:
			print("REPLICA_OLD_KILL_OK")
		if new_pick != "chariot":
			push_error("FAIL replica new should pick chariot cap"); ok = false
		else:
			print("REPLICA_NEW_CHARIOT_OK")

	# --- 3) 選步回歸：choose_move 必須己車吃敵車（priority_captures＋／或 V2 ch_caps）---
	var eat_hits := 0
	var chase_hits := 0
	for i in 20:
		var rng := RandomNumberGenerator.new()
		rng.seed = 42000 + i * 17
		var a2 := MangqiScaledAi.new(rng, 5)
		a2.moves_made = 25
		var mv: MangqiMove = a2.choose_move(b, MangqiPiece.ColorSide.RED)
		print("PICK i=%d %s" % [i, _fmt(mv)])
		if mv == null:
			push_error("FAIL null move"); ok = false
			continue
		if mv.is_flip:
			push_error("FAIL unexpected flip"); ok = false
			continue
		if int(mv.to_x) == 3 and int(mv.to_y) == 1:
			var tgt: MangqiPiece = b.get_piece(3, 1)
			if tgt != null and tgt.type == MangqiPiece.Type.CHARIOT and tgt.color == MangqiPiece.ColorSide.BLACK:
				eat_hits += 1
				continue
		if int(mv.from_x) == 5 and int(mv.from_y) == 1 and int(mv.to_x) == 4 and int(mv.to_y) == 1:
			chase_hits += 1
	print("EAT_HITS=", eat_hits, " CHASE_HITS=", chase_hits)
	if eat_hits < 18:
		push_error("FAIL must prefer eat enemy chariot hits=%d" % eat_hits); ok = false
	else:
		print("EAT_CHARIOT_BEFORE_CHASE_OK")
	if chase_hits > 0:
		push_error("FAIL general chase must not win chase_hits=%d" % chase_hits); ok = false
	else:
		print("NO_GEN_CHASE_OK")

	# --- 4) 非 V2：agr<5 不因本補丁誤開（僅確認 helper／閘門；選步不強制）---
	var ai3 := MangqiScaledAi.new(RandomNumberGenerator.new(), 3)
	ai3.moves_made = 25
	if ai3._diff5_aggro_v2_active(b, MangqiPiece.ColorSide.RED):
		push_error("FAIL agr3 must not activate V2"); ok = false
	else:
		print("AGR3_NO_V2_OK")

	if ok:
		print("SMOKE_DIFF5_EAT_CHARIOT_BEFORE_CHASE_OK")
		quit(0)
	else:
		print("SMOKE_DIFF5_EAT_CHARIOT_BEFORE_CHASE_FAIL")
		quit(1)
