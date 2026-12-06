## Headless §9.4 post: classic 高自測 — 4 Sai↔Sai + 4 Sai(Red)→Mid + 4 Sai(Red)→Easy.
## Does not change AI/rules; only sim harness + output JSON. Compare vs s9post Mid/Easy seeds.
extends SceneTree

const MAX_PLIES: int = 600
const OUT_PATH := "/workspace/mangqi-godot/Docs/sim_classic_hard_ai_s94post.json"

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var t0: int = Time.get_ticks_msec()
	print("SIM_CLASSIC_S94POST_BEGIN max_plies=%d" % MAX_PLIES)
	var sai_vs_sai := _run_series("sai_vs_sai", "sai", 4, 9100)
	var sai_vs_mid := _run_series("sai_vs_mid", "mid", 4, 9200)
	var sai_vs_easy := _run_series("sai_vs_easy", "easy", 4, 9300)
	var elapsed_ms: int = Time.get_ticks_msec() - t0
	var payload := {
		"date": "2026-10-16",
		"label": "§9.4 post — classic Hard/Sai self-test (herd/steer)",
		"max_plies": MAX_PLIES,
		"elapsed_ms": elapsed_ms,
		"fixed_colors": "高=Sai always Red; 對手 Black (Sai/Mid/Easy)",
		"compare_to": "Docs/sim_classic_hard_ai_s9post.json",
		"sai_vs_sai": sai_vs_sai,
		"sai_vs_mid": sai_vs_mid,
		"sai_vs_easy": sai_vs_easy,
		"note": "§9.4 herd after §9.3; chase_losses = wins decided by chase (lost_by_chase). Same Mid/Easy seeds as s9post.",
	}
	var f := FileAccess.open(OUT_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()
		print("WROTE ", OUT_PATH)
	print("SIM_CLASSIC_S94POST_OK elapsed_ms=", elapsed_ms)
	quit(0)

func _run_series(tag: String, black_kind: String, n: int, seed_base: int) -> Dictionary:
	var quality := {
		"red_wins": 0, "black_wins": 0, "draws": 0, "timeouts": 0, "chase_losses": 0,
		"sai_chase_self_loss": 0, "opp_chase_self_loss": 0,
		"plies_sum": 0, "flips": 0, "captures": 0, "quiets": 0,
		"post_hang": 0, "checked_nonflip": 0, "suboptimal_capture": 0,
		"flip_while_hang": 0, "missed_safe_cap": 0, "gen_left_hanging": 0,
		"n": n, "black_kind": black_kind, "high_is_red": true,
	}
	var games: Array = []
	var notes: Array = []
	for g in n:
		var seed_g: int = seed_base + g * 91
		var rep := _play_one(seed_g, black_kind, quality)
		games.append(rep)
		print("%s G%d seed=%d plies=%d out=%s chase=%s caps=%d flips=%d hang=%d miss=%d" % [
			tag, g + 1, seed_g, rep["plies"], rep["outcome"], rep["lost_by_chase"],
			rep["captures"], rep["flips"], rep["flags"]["post_hang"], rep["flags"]["missed_safe_cap"]
		])
		for n0 in rep["notes"]:
			if notes.size() < 12:
				notes.append("G%d: %s" % [g + 1, n0])
	var avg: float = float(quality["plies_sum"]) / float(maxi(1, n))
	# High (Red Sai) perspective for vs Mid/Easy; for Sai↔Sai both are high.
	quality["high_wins"] = quality["red_wins"]
	quality["high_losses"] = quality["black_wins"]
	quality["avg_plies"] = avg
	quality["games"] = games
	quality["sample_notes"] = notes
	quality["hang_rate"] = float(quality["post_hang"]) / float(maxi(1, quality["checked_nonflip"]))
	print("--- %s SUMMARY ---" % tag)
	print("W/L/D/T/chase=", quality["red_wins"], "/", quality["black_wins"], "/", quality["draws"], "/",
		quality["timeouts"], "/", quality["chase_losses"],
		" avg_plies=", avg,
		" sai_chase_self=", quality["sai_chase_self_loss"],
		" opp_chase_self=", quality["opp_chase_self_loss"])
	return quality

func _make_black_ai(kind: String, rng: RandomNumberGenerator):
	if kind == "sai":
		var a = MangqiSaiAi.new(rng)
		a.reset_script()
		return a
	if kind == "mid":
		return MangqiMidAi.new(rng)
	return MangqiEasyAi.new(rng)

func _play_one(seed_g: int, black_kind: String, quality: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_g
	var rules := MangqiMatchRules.new()
	rules.start_new_match(rng)

	var rng_r := RandomNumberGenerator.new()
	rng_r.seed = seed_g + 11
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = seed_g + 22
	var red_ai = MangqiSaiAi.new(rng_r)
	red_ai.reset_script()
	var black_ai = _make_black_ai(black_kind, rng_b)

	var flags := {
		"post_hang": 0, "suboptimal_capture": 0, "flip_while_hang": 0,
		"missed_safe_cap": 0, "gen_left_hanging": 0,
	}
	var notes: Array = []
	var flips := 0
	var caps := 0
	var quiets := 0
	var guard := 0

	var open_legal: Array = rules.get_legal_moves()
	if open_legal.is_empty():
		quality["timeouts"] += 1
		return {
			"seed": seed_g, "plies": 0, "outcome": "TIMEOUT", "lost_by_chase": false,
			"captures": 0, "flips": 0, "quiets": 0, "flags": flags, "notes": ["no opening"],
			"dark_left": 32, "red_left": 16, "black_left": 16,
		}
	var open: MangqiMove = open_legal[rng.randi_range(0, open_legal.size() - 1)]
	rules.try_play_move(open)
	flips += 1
	quality["flips"] += 1
	guard = 1
	if open.is_flip:
		var revealed: MangqiPiece = rules.board.get_piece(open.from_x, open.from_y)
		if revealed != null and int(revealed.color) == int(MangqiPiece.ColorSide.RED):
			red_ai.moves_made = 1
		elif revealed != null and black_kind == "sai" and int(revealed.color) == int(MangqiPiece.ColorSide.BLACK):
			black_ai.moves_made = 1

	while rules.get_outcome() == MangqiWinCondition.Outcome.NONE and guard < MAX_PLIES:
		var side: MangqiPiece.ColorSide = rules.side_to_move
		var legal: Array = rules.get_legal_moves()
		if legal.is_empty():
			notes.append("ply%d NO_LEGAL side=%d" % [guard, int(side)])
			break
		var move: MangqiMove = null
		if side == MangqiPiece.ColorSide.RED:
			move = (red_ai as MangqiSaiAi).choose_move(rules.board, side, rules.chase_delay)
		elif black_kind == "sai":
			move = (black_ai as MangqiSaiAi).choose_move(rules.board, side, rules.chase_delay)
		else:
			move = black_ai.choose_move(rules.board, side)
		if move == null:
			notes.append("ply%d NULL_MOVE" % guard)
			break
		if not _move_in(legal, move):
			var alt: MangqiMove = null
			for m in legal:
				if m.is_flip == move.is_flip and m.from_x == move.from_x and m.from_y == move.from_y \
						and m.to_x == move.to_x and m.to_y == move.to_y:
					alt = m
					break
			if alt == null:
				move = legal[rng.randi_range(0, legal.size() - 1)]
			else:
				move = alt
		_analyze(rules, legal, move, side, flags, notes, guard)
		if not rules.try_play_move(move):
			notes.append("ply%d FAIL_APPLY fx=%d fy=%d" % [guard, move.from_x, move.from_y])
			break
		if move.is_flip:
			flips += 1
			quality["flips"] += 1
		elif move.is_capture:
			caps += 1
			quality["captures"] += 1
		else:
			quiets += 1
			quality["quiets"] += 1
		guard += 1

	quality["plies_sum"] += rules.plies_played
	for k in flags.keys():
		quality[k] += flags[k]
	quality["checked_nonflip"] += maxi(0, rules.plies_played - flips)

	var outcome := "TIMEOUT"
	var out_i: int = rules.get_outcome()
	if out_i == MangqiWinCondition.Outcome.RED_WIN:
		outcome = "RED_WIN"
		quality["red_wins"] += 1
		if rules.lost_by_chase:
			quality["chase_losses"] += 1
			# Black lost by chase → if black is Sai in selfplay, Sai self-loss; else opp self-loss
			if black_kind == "sai":
				quality["sai_chase_self_loss"] += 1
			else:
				quality["opp_chase_self_loss"] += 1
	elif out_i == MangqiWinCondition.Outcome.BLACK_WIN:
		outcome = "BLACK_WIN"
		quality["black_wins"] += 1
		if rules.lost_by_chase:
			quality["chase_losses"] += 1
			# Red (Sai) lost by chase
			quality["sai_chase_self_loss"] += 1
	elif out_i == MangqiWinCondition.Outcome.DRAW:
		outcome = "DRAW"
		quality["draws"] += 1
	else:
		quality["timeouts"] += 1

	return {
		"seed": seed_g,
		"plies": rules.plies_played,
		"outcome": outcome,
		"lost_by_chase": rules.lost_by_chase,
		"captures": caps,
		"flips": flips,
		"quiets": quiets,
		"flags": flags,
		"notes": notes,
		"dark_left": MangqiAiEval.count_dark(rules.board),
		"red_left": rules.board.count_pieces(MangqiPiece.ColorSide.RED),
		"black_left": rules.board.count_pieces(MangqiPiece.ColorSide.BLACK),
	}

func _move_in(legal: Array, move: MangqiMove) -> bool:
	for m in legal:
		if m.from_x == move.from_x and m.from_y == move.from_y \
				and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
			return true
	return false

func _analyze(rules: MangqiMatchRules, legal: Array, move: MangqiMove, side: MangqiPiece.ColorSide,
		flags: Dictionary, notes: Array, ply: int) -> void:
	var hang_before: int = MangqiAiEval.hanging_own_value(rules.board, side)
	if move.is_flip:
		if hang_before >= MangqiAiEval.material_value(MangqiPiece.Type.HORSE):
			flags["flip_while_hang"] += 1
			if notes.size() < 4:
				notes.append("ply%d 己子被掛仍翻 hang=%d" % [ply, hang_before])
		return
	var best_safe := -1
	var chose_gain := MangqiAiEval.capture_gain(rules.board, move)
	var any_safe_cap := false
	for m in legal:
		if m == null or m.is_flip:
			continue
		var g: int = MangqiAiEval.capture_gain(rules.board, m)
		if g <= 0 and not m.is_capture:
			continue
		var free: bool = MangqiAiEval.gives_free_capture(rules.board, m, side)
		var net: int = MangqiAiEval.net_trade(rules.board, m, side)
		if not free and net >= 0 and g > 0:
			any_safe_cap = true
			if g > best_safe:
				best_safe = g
	if any_safe_cap and chose_gain <= 0:
		flags["missed_safe_cap"] += 1
		if notes.size() < 5:
			notes.append("ply%d 有安全吃卻不吃 best=%d" % [ply, best_safe])
	elif any_safe_cap and chose_gain > 0 and best_safe - chose_gain >= 24:
		flags["suboptimal_capture"] += 1
		if notes.size() < 5:
			notes.append("ply%d 吃子價值 %d < 最佳安全 %d" % [ply, chose_gain, best_safe])
	var sim: MangqiBoard = MangqiAiEval.simulate_move(rules.board, move, side)
	if MangqiAiEval.is_under_attack(sim, move.to_x, move.to_y, side):
		var landed: MangqiPiece = sim.get_piece(move.to_x, move.to_y)
		var gain: int = MangqiAiEval.capture_gain(rules.board, move)
		var land_v: int = MangqiAiEval.material_value(landed.type) if landed != null else 0
		if gain - land_v <= 0:
			flags["post_hang"] += 1
			if notes.size() < 6:
				notes.append("ply%d 著後送子@%d,%d net=%d" % [ply, move.to_x, move.to_y, gain - land_v])
	if MangqiAiEval.own_general_threatened(sim, side) and not MangqiAiEval.own_general_threatened(rules.board, side):
		flags["gen_left_hanging"] += 1
