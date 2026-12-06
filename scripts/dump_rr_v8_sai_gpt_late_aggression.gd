## One-off: why Sai didn't attack despite major_lead in RR V8 chase-losses vs GPT.
## Logs Sai's last ~30 decisions: move kind, major_lead, available caps, chase preview.
extends SceneTree

const MAX_PLIES: int = 400
const TAIL: int = 30

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("DUMP_RR_V8_SAI_LATE_AGGRO_BEGIN")
	_replay_game(1, 38200, true, "easy", "sai")
	_replay_game(2, 38297, false, "easy", "sai")
	print("DUMP_RR_V8_SAI_LATE_AGGRO_OK")
	quit()

func _replay_game(game_n: int, seed_g: int, a_is_red: bool, a_id: String, b_id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_g
	var rules := MangqiMatchRules.new()
	rules.start_new_match(rng)

	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = seed_g + 11
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = seed_g + 22
	var ai_a = _make_ai(a_id, rng_a)
	var ai_b = _make_ai(b_id, rng_b)

	var red_id: String = a_id if a_is_red else b_id
	var black_id: String = b_id if a_is_red else a_id
	var red_ai = ai_a if a_is_red else ai_b
	var black_ai = ai_b if a_is_red else ai_a

	var last_move: MangqiMove = null
	var guard := 0
	var end_reason := "timeout"
	var noncap_streak := 0
	var sai_log: Array = []  # Dictionary per Sai turn

	var open_legal: Array = rules.get_legal_moves()
	var open: MangqiMove = open_legal[rng.randi_range(0, open_legal.size() - 1)]
	rules.try_play_move(open)
	last_move = MangqiMove.new(open.from_x, open.from_y, open.to_x, open.to_y, open.is_flip, open.is_capture)
	guard = 1
	if open.is_flip:
		var revealed: MangqiPiece = rules.board.get_piece(open.from_x, open.from_y)
		if revealed != null:
			if int(revealed.color) == int(MangqiPiece.ColorSide.RED) and red_id == "sai":
				(red_ai as MangqiSaiAi).moves_made = 1
			elif int(revealed.color) == int(MangqiPiece.ColorSide.BLACK) and black_id == "sai":
				(black_ai as MangqiSaiAi).moves_made = 1

	while rules.get_outcome() == MangqiWinCondition.Outcome.NONE and guard < MAX_PLIES:
		var side: MangqiPiece.ColorSide = rules.side_to_move
		var legal: Array = rules.get_legal_moves()
		if legal.is_empty():
			end_reason = "no_move"
			break
		var is_red_turn: bool = (side == MangqiPiece.ColorSide.RED)
		var cur_id: String = red_id if is_red_turn else black_id
		var cur_ai = red_ai if is_red_turn else black_ai
		var move: MangqiMove = null

		var pre_snap := {}
		if cur_id == "sai":
			(cur_ai as MangqiSaiAi).last_opp_move = last_move
			pre_snap = _analyze_before(rules.board, side, legal, rules.chase_delay, cur_ai)

		if cur_id == "sai":
			move = cur_ai.choose_move(rules.board, side, rules.chase_delay)
		else:
			move = cur_ai.choose_move(rules.board, side)
		if move == null:
			end_reason = "no_move"
			break
		if not _move_in(legal, move):
			var alt: MangqiMove = null
			for m in legal:
				if m.from_x == move.from_x and m.from_y == move.from_y \
						and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
					alt = m
					break
			move = alt if alt != null else legal[rng.randi_range(0, legal.size() - 1)]

		if cur_id == "sai":
			var kind := "quiet"
			if move.is_flip:
				kind = "flip"
			elif move.is_capture or _looks_cap(rules.board, move, side):
				kind = "cap"
			var preview: Dictionary = rules.chase_delay.preview_observe(rules.board, move, int(side))
			var extends_chase: bool = bool(preview.get("same_pursuit", false)) and kind == "quiet"
			var would_warn: bool = bool(preview.get("warned", false))
			var post_streak: int = int(preview.get("pursuit_streak", 0))
			var skipped_cap: bool = (kind != "cap") and int(pre_snap.get("n_reduce", 0)) > 0
			var skipped_major: bool = (kind != "cap") and int(pre_snap.get("n_lead2_major", 0)) > 0
			sai_log.append({
				"ply": rules.plies_played + 1,
				"mm": (cur_ai as MangqiSaiAi).moves_made,  # after choose will +1; capture pre
				"handoff": (cur_ai as MangqiSaiAi).last_handoff_diff5,
				"kind": kind,
				"lead": int(pre_snap.get("lead", 0)),
				"eff": int(pre_snap.get("eff", 0)),
				"n_reduce": int(pre_snap.get("n_reduce", 0)),
				"n_safe_cap": int(pre_snap.get("n_safe_cap", 0)),
				"n_even_cap": int(pre_snap.get("n_even_cap", 0)),
				"n_lead2_major": int(pre_snap.get("n_lead2_major", 0)),
				"n_pressure_q": int(pre_snap.get("n_pressure_q", 0)),
				"n_safe_q": int(pre_snap.get("n_safe_q", 0)),
				"n_flip": int(pre_snap.get("n_flip", 0)),
				"dark": int(pre_snap.get("dark", 0)),
				"chase_streak_before": rules.chase_delay.pursuit_streak if rules.chase_delay.current_pursuit_side == int(side) else 0,
				"chase_warn_before": rules.chase_delay.warning_count,
				"extends_chase": extends_chase,
				"would_warn": would_warn,
				"post_streak": post_streak,
				"skipped_cap": skipped_cap,
				"skipped_major": skipped_major,
				"mv": "%s(%d,%d)->(%d,%d)" % [
					_piece_label(rules.board, move.from_x, move.from_y),
					move.from_x, move.from_y, move.to_x, move.to_y
				],
				"tgt": _tgt_label(rules.board, move, side),
			})

		if not rules.try_play_move(move):
			end_reason = "apply_fail"
			break
		last_move = MangqiMove.new(move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture)
		if move.is_flip:
			noncap_streak += 1
		elif move.is_capture:
			noncap_streak = 0
		else:
			noncap_streak += 1
		guard += 1
		var rl: int = rules.board.count_pieces(MangqiPiece.ColorSide.RED)
		var bl: int = rules.board.count_pieces(MangqiPiece.ColorSide.BLACK)
		if rl <= 3 and bl <= 3 and noncap_streak >= 60:
			end_reason = "draw"
			break

	var out_i: int = rules.get_outcome()
	if end_reason == "draw":
		pass
	elif out_i == MangqiWinCondition.Outcome.NONE:
		end_reason = "timeout"
	elif rules.lost_by_chase:
		end_reason = "chase"
	elif out_i == MangqiWinCondition.Outcome.DRAW:
		end_reason = "draw"
	else:
		end_reason = "wipe"

	var winner := "timeout"
	if out_i == MangqiWinCondition.Outcome.DRAW or end_reason == "draw":
		winner = "draw"
	elif out_i == MangqiWinCondition.Outcome.RED_WIN:
		winner = red_id
	elif out_i == MangqiWinCondition.Outcome.BLACK_WIN:
		winner = black_id

	var sai_side: MangqiPiece.ColorSide = MangqiPiece.ColorSide.BLACK if red_id == "easy" else MangqiPiece.ColorSide.RED
	var gpt_side: MangqiPiece.ColorSide = MangqiPiece.ColorSide.RED if red_id == "easy" else MangqiPiece.ColorSide.BLACK
	var sai_maj := MangqiScaledAi._count_revealed_majors(rules.board, sai_side)
	var gpt_maj := MangqiScaledAi._count_revealed_majors(rules.board, gpt_side)

	print("====")
	print("GAME%d seed=%d red=%s black=%s plies=%d winner=%s reason=%s chase_warn=%d Sai_maj=%d GPT_maj=%d lead=%d" % [
		game_n, seed_g, red_id, black_id, rules.plies_played, winner, end_reason,
		rules.chase_delay.warning_count, sai_maj, gpt_maj, sai_maj - gpt_maj
	])

	# Aggregate whole-game Sai after handoff
	var after_h := 0
	var c_quiet := 0
	var c_cap := 0
	var c_flip := 0
	var c_ext := 0
	var c_skip_cap := 0
	var c_skip_maj := 0
	var lead_hist := {}
	for e in sai_log:
		if not bool(e.get("handoff", false)) and int(e.get("mm", 0)) < 10:
			# mm is post-increment confusing; use handoff flag after choose — actually we snap before choose
			pass
		# After choose_move, handoff flag is set; we read last_handoff AFTER choose so it's correct for that move
	# Recompute: handoff true means this move was from scaled5
	for e in sai_log:
		if not bool(e["handoff"]):
			continue
		after_h += 1
		match String(e["kind"]):
			"cap":
				c_cap += 1
			"flip":
				c_flip += 1
			_:
				c_quiet += 1
		if bool(e["extends_chase"]):
			c_ext += 1
		if bool(e["skipped_cap"]):
			c_skip_cap += 1
		if bool(e["skipped_major"]):
			c_skip_maj += 1
		var L: int = int(e["lead"])
		lead_hist[L] = int(lead_hist.get(L, 0)) + 1

	print("GAME%d AFTER_HANDOFF sai_moves=%d quiet=%d cap=%d flip=%d chase_ext=%d skipped_avail_cap=%d skipped_lead2_major=%d lead_hist=%s" % [
		game_n, after_h, c_quiet, c_cap, c_flip, c_ext, c_skip_cap, c_skip_maj, str(lead_hist)
	])
	print("GAME%d SKIPPED_CAP_MOVES:" % game_n)
	for e_sk in sai_log:
		if bool(e_sk.get("handoff", false)) and bool(e_sk.get("skipped_cap", false)):
			print("  ply=%d kind=%s lead=%d reduce=%d L2maj=%d pressQ=%d %s %s" % [int(e_sk["ply"]), String(e_sk["kind"]), int(e_sk["lead"]), int(e_sk["n_reduce"]), int(e_sk["n_lead2_major"]), int(e_sk["n_pressure_q"]), String(e_sk["mv"]), String(e_sk["tgt"])])

	# Last TAIL Sai handoff moves
	var handoff_entries: Array = []
	for e2 in sai_log:
		if bool(e2["handoff"]):
			handoff_entries.append(e2)
	var start_i: int = maxi(0, handoff_entries.size() - TAIL)
	print("GAME%d LAST_%d_HANDOFF_MOVES (of %d):" % [game_n, TAIL, handoff_entries.size()])
	for i in range(start_i, handoff_entries.size()):
		var e3: Dictionary = handoff_entries[i]
		print(
			"  ply=%d kind=%s lead=%d eff=%d reduce=%d safeC=%d evenC=%d L2maj=%d pressQ=%d safeQ=%d flip=%d dark=%d streak=%d->%d warn=%d ext=%s would_warn=%s skipC=%s skipM=%s %s %s" % [
				int(e3["ply"]), String(e3["kind"]), int(e3["lead"]), int(e3["eff"]),
				int(e3["n_reduce"]), int(e3["n_safe_cap"]), int(e3["n_even_cap"]), int(e3["n_lead2_major"]),
				int(e3["n_pressure_q"]), int(e3["n_safe_q"]), int(e3["n_flip"]), int(e3["dark"]),
				int(e3["chase_streak_before"]), int(e3["post_streak"]), int(e3["chase_warn_before"]),
				str(e3["extends_chase"]), str(e3["would_warn"]),
				str(e3["skipped_cap"]), str(e3["skipped_major"]),
				String(e3["mv"]), String(e3["tgt"])
			]
		)

	# Count late (last TAIL) specifically
	var t_quiet := 0
	var t_cap := 0
	var t_flip := 0
	var t_ext := 0
	var t_skip := 0
	var t_lead_ge1 := 0
	var t_lead_ge2 := 0
	var t_reduce0_when_lead := 0
	for i2 in range(start_i, handoff_entries.size()):
		var e4: Dictionary = handoff_entries[i2]
		match String(e4["kind"]):
			"cap":
				t_cap += 1
			"flip":
				t_flip += 1
			_:
				t_quiet += 1
		if bool(e4["extends_chase"]):
			t_ext += 1
		if bool(e4["skipped_cap"]):
			t_skip += 1
		if int(e4["lead"]) >= 1:
			t_lead_ge1 += 1
			if int(e4["n_reduce"]) == 0:
				t_reduce0_when_lead += 1
		if int(e4["lead"]) >= 2:
			t_lead_ge2 += 1
	print("GAME%d TAIL_SUMMARY quiet=%d cap=%d flip=%d chase_ext=%d skipped_cap=%d lead>=1=%d lead>=2=%d reduce=0_while_lead=%d" % [
		game_n, t_quiet, t_cap, t_flip, t_ext, t_skip, t_lead_ge1, t_lead_ge2, t_reduce0_when_lead
	])

func _analyze_before(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array, chase: MangqiChaseDelay, sai) -> Dictionary:
	var lead: int = MangqiScaledAi.major_lead(board, side)
	var base_agr: int = 5
	var eff: int = MangqiScaledAi.effective_aggression(base_agr, lead)
	var dark: int = MangqiAiEval.count_dark(board)
	var opp: MangqiPiece.ColorSide = (
		MangqiPiece.ColorSide.BLACK if side == MangqiPiece.ColorSide.RED else MangqiPiece.ColorSide.RED
	)
	# Mirror scaled classification lightly
	var n_reduce := 0
	var n_safe := 0
	var n_even := 0
	var n_l2 := 0
	var n_press := 0
	var n_sq := 0
	var n_fl := 0
	var last_soldier: bool = MangqiScaledAi.dead_soldiers(board, side) >= 4 and MangqiScaledAi.count_soldiers_on_board(board, side) > 0
	var horse_v: int = MangqiScaledAi.V_HORSE
	var soldier_v: int = MangqiScaledAi.scaled_piece_value(board, side, MangqiPiece.Type.SOLDIER)
	var min_net: int = -soldier_v  # approx for eff5
	# Use real min_net via a temp scaled if needed — approximate from known table
	# DIFF5 min_net typically allows negative; use -soldier
	for m in legal:
		if m.is_flip:
			n_fl += 1
			continue
		var gain: int = 0
		var t: MangqiPiece = board.get_piece(m.to_x, m.to_y)
		if t != null and t.is_revealed and t.color != side:
			gain = MangqiScaledAi.scaled_piece_value(board, t.color, t.type)
		var is_cap: bool = m.is_capture or gain > 0
		if is_cap:
			var sim2: MangqiBoard = MangqiAiEval.simulate_move(board, m, side)
			var reduces: bool = sim2.count_pieces(opp) < board.count_pieces(opp)
			if reduces:
				n_reduce += 1
			var net: int = MangqiScaledAi._net_trade(board, m, side)
			var free: bool = MangqiAiEval.gives_free_capture(board, m, side)
			var lead2_sac: bool = (
				lead >= 2
				and (t != null and t.is_revealed and t.color != side
					and (t.type == MangqiPiece.Type.GENERAL or t.type == MangqiPiece.Type.CHARIOT))
			)
			# approximate sac ok
			if lead2_sac:
				var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
				var ok := true
				if free and mover != null:
					if mover.type == MangqiPiece.Type.GENERAL or mover.type == MangqiPiece.Type.CHARIOT:
						ok = false
					elif mover.type == MangqiPiece.Type.SOLDIER and last_soldier:
						ok = false
				if ok:
					n_l2 += 1
			if (not free and net >= min_net) or MangqiAiEval.is_general_capture(board, m):
				n_safe += 1
			elif lead >= 1 and reduces and net >= -soldier_v * 2:
				n_even += 1
			elif net >= 0 or net >= -soldier_v:
				n_even += 1
		else:
			# pressure?
			var simq: MangqiBoard = MangqiAiEval.simulate_move(board, m, side)
			var landed: MangqiPiece = simq.get_piece(m.to_x, m.to_y)
			var freeq: bool = MangqiAiEval.gives_free_capture(board, m, side)
			if freeq:
				continue
			var press := false
			if landed != null and landed.is_revealed:
				var dx := [1, -1, 0, 0]
				var dy := [0, 0, 1, -1]
				for d in 4:
					var tx: int = m.to_x + dx[d]
					var ty: int = m.to_y + dy[d]
					var tt: MangqiPiece = simq.get_piece(tx, ty)
					if tt == null or not tt.is_on_board or not tt.is_revealed:
						continue
					if tt.color != opp:
						continue
					if MangqiCaptureRules.can_capture(landed, tt):
						press = true
						break
			if press:
				n_press += 1
			else:
				n_sq += 1
	return {
		"lead": lead,
		"eff": eff,
		"dark": dark,
		"n_reduce": n_reduce,
		"n_safe_cap": n_safe,
		"n_even_cap": n_even,
		"n_lead2_major": n_l2,
		"n_pressure_q": n_press,
		"n_safe_q": n_sq,
		"n_flip": n_fl,
	}

func _looks_cap(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	var t: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	return t != null and t.is_revealed and t.color != side

func _piece_label(board: MangqiBoard, x: int, y: int) -> String:
	var p: MangqiPiece = board.get_piece(x, y)
	if p == null:
		return "?"
	var names := {
		MangqiPiece.Type.GENERAL: "將",
		MangqiPiece.Type.CHARIOT: "車",
		MangqiPiece.Type.HORSE: "馬",
		MangqiPiece.Type.CANNON: "炮",
		MangqiPiece.Type.ADVISOR: "士",
		MangqiPiece.Type.ELEPHANT: "象",
		MangqiPiece.Type.SOLDIER: "卒",
	}
	var nm: String = names.get(p.type, "?")
	if not p.is_revealed:
		return nm + "暗"
	return nm

func _tgt_label(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> String:
	if move.is_flip:
		return "FLIP"
	var t: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	if t != null and t.is_revealed and t.color != side:
		return "EAT-" + _piece_label(board, move.to_x, move.to_y)
	# adjacent enemies after-from for chase hint
	var adj: Array = []
	var dirs := [[1,0],[-1,0],[0,1],[0,-1]]
	# peek destination neighbors on current board roughly (pre-move)
	for d in dirs:
		var nx: int = move.to_x + d[0]
		var ny: int = move.to_y + d[1]
		if not board.is_in_bounds(nx, ny):
			continue
		var n: MangqiPiece = board.get_piece(nx, ny)
		if n != null and n.is_on_board and n.is_revealed and n.color != side:
			adj.append(_piece_label(board, nx, ny))
	if adj.size() > 0:
		return "near:" + ",".join(adj)
	return ""

func _make_ai(tier_id: String, rng: RandomNumberGenerator):
	match tier_id:
		"easy":
			return MangqiEasyAi.new(rng)
		"sai":
			var sai := MangqiSaiAi.new(rng)
			sai.reset_script()
			return sai
		_:
			return MangqiEasyAi.new(rng)

func _move_in(legal: Array, move: MangqiMove) -> bool:
	for m in legal:
		if m.from_x == move.from_x and m.from_y == move.from_y \
				and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
			return true
	return false
