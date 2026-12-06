## Headless: classic「高」= Sai vs Sai + Sai(Red) vs Mid(Black). Quality for HARD_AI_UPGRADE.
extends SceneTree

const GAMES: int = 10
const MAX_PLIES: int = 600

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SIM_CLASSIC_HARD_BEGIN")
	var selfplay := _run_series("sai_vs_sai", true, GAMES)
	var vs_mid := _run_series("sai_vs_mid", false, GAMES)
	var out_path := "/workspace/mangqi-godot/Docs/sim_classic_hard_ai.json"
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"sai_vs_sai": selfplay,
			"sai_vs_mid": vs_mid,
			"note": "Classic Hard (高) wires MangqiSaiAi in match_session.gd."
		}, "\t"))
		f.close()
		print("WROTE ", out_path)
	print("SIM_CLASSIC_HARD_OK")
	quit(0)

func _run_series(tag: String, both_sai: bool, n: int) -> Dictionary:
	var quality := {
		"red_wins": 0, "black_wins": 0, "draws": 0, "timeouts": 0, "chase_losses": 0,
		"plies_sum": 0, "flips": 0, "captures": 0, "quiets": 0,
		"post_hang": 0, "checked_nonflip": 0, "suboptimal_capture": 0,
		"flip_while_hang": 0, "missed_safe_cap": 0, "gen_left_hanging": 0,
	}
	var games: Array = []
	var notes: Array = []
	for g in n:
		var seed_g: int = 7100 + g * 91
		var rep := _play_one(seed_g, both_sai, quality)
		games.append(rep)
		print("%s G%d seed=%d plies=%d out=%s chase=%s caps=%d flips=%d hang=%d miss=%d" % [
			tag, g + 1, seed_g, rep["plies"], rep["outcome"], rep["lost_by_chase"],
			rep["captures"], rep["flips"], rep["flags"]["post_hang"], rep["flags"]["missed_safe_cap"]
		])
		for n0 in rep["notes"]:
			if notes.size() < 12:
				notes.append("G%d: %s" % [g + 1, n0])
	var avg: float = float(quality["plies_sum"]) / float(n)
	print("--- %s SUMMARY ---" % tag)
	print("W/L/D/T=", quality["red_wins"], "/", quality["black_wins"], "/", quality["draws"], "/", quality["timeouts"],
		" avg_plies=", avg, " chase=", quality["chase_losses"])
	print("quality=", JSON.stringify(quality))
	quality["avg_plies"] = avg
	quality["games"] = games
	quality["sample_notes"] = notes
	quality["hang_rate"] = float(quality["post_hang"]) / float(maxi(1, quality["checked_nonflip"]))
	return quality

func _play_one(seed_g: int, both_sai: bool, quality: Dictionary) -> Dictionary:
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
	var black_ai
	if both_sai:
		black_ai = MangqiSaiAi.new(rng_b)
		black_ai.reset_script()
	else:
		black_ai = MangqiMidAi.new(rng_b)

	var flags := {
		"post_hang": 0, "suboptimal_capture": 0, "flip_while_hang": 0,
		"missed_safe_cap": 0, "gen_left_hanging": 0,
	}
	var notes: Array = []
	var flips := 0
	var caps := 0
	var quiets := 0
	var guard := 0

	# Opening flip: random legal (avoid building Sai chariot order on wrong colour).
	var open_legal: Array = rules.get_legal_moves()
	if open_legal.is_empty():
		quality["timeouts"] += 1
		return {"plies": 0, "outcome": "TIMEOUT", "lost_by_chase": false, "captures": 0, "flips": 0, "quiets": 0, "flags": flags, "notes": ["no opening"], "dark_left": 32, "red_left": 16, "black_left": 16}
	var open: MangqiMove = open_legal[rng.randi_range(0, open_legal.size() - 1)]
	rules.try_play_move(open)
	flips += 1
	quality["flips"] += 1
	guard = 1
	# Count opening as Sai's first move if red flipped, etc. — sync moves_made lightly
	if open.is_flip:
		var revealed: MangqiPiece = rules.board.get_piece(open.from_x, open.from_y)
		if revealed != null:
			if int(revealed.color) == int(MangqiPiece.ColorSide.RED):
				red_ai.moves_made = 1
			elif both_sai:
				black_ai.moves_made = 1

	while rules.get_outcome() == MangqiWinCondition.Outcome.NONE and guard < MAX_PLIES:
		var side: MangqiPiece.ColorSide = rules.side_to_move
		var legal: Array = rules.get_legal_moves()
		if legal.is_empty():
			notes.append("ply%d NO_LEGAL side=%d" % [guard, int(side)])
			break
		var ai = red_ai if side == MangqiPiece.ColorSide.RED else black_ai
		var move: MangqiMove = null
		if ai is MangqiSaiAi:
			move = ai.choose_move(rules.board, side, rules.chase_delay)
		else:
			move = ai.choose_move(rules.board, side)
		if move == null:
			notes.append("ply%d NULL_MOVE" % guard)
			break
		# Must be in legal set (Sai may propose banned then fallback); clamp to legal if needed
		if not _move_in(legal, move):
			# Prefer any legal flip/capture from AI legal intersection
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
	elif out_i == MangqiWinCondition.Outcome.BLACK_WIN:
		outcome = "BLACK_WIN"
		quality["black_wins"] += 1
		if rules.lost_by_chase:
			quality["chase_losses"] += 1
	elif out_i == MangqiWinCondition.Outcome.DRAW:
		outcome = "DRAW"
		quality["draws"] += 1
	else:
		quality["timeouts"] += 1

	return {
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
