## Headless: four-mode Hard vs Hard + Hard vs Easy. Track river-cross / half / quality.
extends SceneTree

const GAMES: int = 10
const MAX_PLIES: int = 800

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SIM_FOUR_HARD_BEGIN")
	var hh := _run_series("hard_vs_hard", MangqiFourMatchSession.AiLevel.HARD, MangqiFourMatchSession.AiLevel.HARD, GAMES)
	var he := _run_series("hard_vs_easy", MangqiFourMatchSession.AiLevel.HARD, MangqiFourMatchSession.AiLevel.EASY, GAMES)
	var out_path := "/workspace/mangqi-godot/Docs/sim_four_hard_ai.json"
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"hard_vs_hard": hh,
			"hard_vs_easy": he,
			"note": "Four Hard = MangqiFourAi bucket HARD (no search). Player seats use level_a; opp seats use level_b."
		}, "\t"))
		f.close()
		print("WROTE ", out_path)
	print("SIM_FOUR_HARD_OK")
	quit(0)

func _run_series(tag: String, level_player: int, level_opp: int, n: int) -> Dictionary:
	var quality := {
		"player_wins": 0, "opp_wins": 0, "draws": 0, "timeouts": 0, "chase_losses": 0,
		"plies_sum": 0, "flips": 0, "captures": 0, "passes": 0,
		"cross_river_player": 0, "cross_river_opp": 0,
		"post_hang": 0, "checked_nonflip": 0, "suboptimal_capture": 0,
		"missed_safe_cap": 0, "flip_while_hang": 0,
	}
	var games: Array = []
	var notes: Array = []
	for g in n:
		var seed_g: int = 8100 + g * 83
		var rep := _play_one(seed_g, level_player, level_opp, quality)
		games.append(rep)
		print("%s G%d seed=%d plies=%d out=%s crossP=%s crossO=%s caps=%d passes=%d" % [
			tag, g + 1, seed_g, rep["plies"], rep["outcome"],
			rep["player_crossed"], rep["opp_crossed"], rep["captures"], rep["passes"]
		])
		for n0 in rep["notes"]:
			if notes.size() < 12:
				notes.append("G%d: %s" % [g + 1, n0])
	var avg: float = float(quality["plies_sum"]) / float(n)
	print("--- %s SUMMARY ---" % tag)
	print("P/O/D/T=", quality["player_wins"], "/", quality["opp_wins"], "/", quality["draws"], "/", quality["timeouts"],
		" avg=", avg, " crossP=", quality["cross_river_player"], " crossO=", quality["cross_river_opp"])
	print("quality=", quality)
	quality["avg_plies"] = avg
	quality["games"] = games
	quality["sample_notes"] = notes
	quality["hang_rate"] = float(quality["post_hang"]) / float(maxi(1, quality["checked_nonflip"]))
	return quality

func _play_one(seed_g: int, level_player: int, level_opp: int, quality: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_g
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(rng)
	var rng_p := RandomNumberGenerator.new()
	rng_p.seed = seed_g + 1
	var rng_o := RandomNumberGenerator.new()
	rng_o.seed = seed_g + 2
	var ai_p := MangqiFourAi.new(rng_p, level_player)
	var ai_o := MangqiFourAi.new(rng_o, level_opp)

	var flags := {
		"post_hang": 0, "suboptimal_capture": 0, "missed_safe_cap": 0, "flip_while_hang": 0,
	}
	var notes: Array = []
	var flips := 0
	var caps := 0
	var quiets := 0
	var passes := 0
	var player_crossed := false
	var opp_crossed := false
	var seen_player_cross := false
	var seen_opp_cross := false
	var guard := 0

	while not rules.is_finished() and guard < MAX_PLIES:
		var pc: int = rules.resolve_passes()
		passes += pc
		quality["passes"] += pc
		if rules.is_finished():
			break
		var legal: Array = rules.get_legal_moves()
		if legal.is_empty():
			notes.append("ply%d empty_legal after pass phase=%d" % [guard, rules.phase])
			break
		var is_player: bool = rules.current_actor_is_player()
		var ai: MangqiFourAi = ai_p if is_player else ai_o
		var side: int = rules.acting_color()
		var move: MangqiMove = ai.choose_move(rules)
		if move == null:
			rules.advance_phase()
			rules.resolve_passes()
			guard += 1
			continue
		if rules.colors_assigned and side >= 0:
			_analyze(rules, legal, move, side, flags, notes, guard)
		if not rules.try_play_move(move):
			notes.append("ply%d FAIL_APPLY" % guard)
			break
		if move.is_flip:
			flips += 1
			quality["flips"] += 1
		elif move.is_capture:
			caps += 1
			quality["captures"] += 1
		else:
			quiets += 1
		# River-cross tracking: side cleared own half and has piece on other half
		if rules.colors_assigned:
			var pcol: int = rules.player_color
			var ocol: int = rules.opponent_color
			if not seen_player_cross and _has_crossed(rules, pcol):
				seen_player_cross = true
				player_crossed = true
				quality["cross_river_player"] += 1
			if not seen_opp_cross and _has_crossed(rules, ocol):
				seen_opp_cross = true
				opp_crossed = true
				quality["cross_river_opp"] += 1
		guard += 1

	quality["plies_sum"] += rules.plies_played
	for k in flags.keys():
		quality[k] += flags[k]
	quality["checked_nonflip"] += maxi(0, rules.plies_played - flips)

	var outcome := "TIMEOUT"
	var out_i: int = rules.get_outcome()
	# Map red/black win to player/opp via colors
	if out_i == MangqiWinCondition.Outcome.RED_WIN:
		if rules.player_color == MangqiPiece.ColorSide.RED:
			outcome = "PLAYER_WIN"
			quality["player_wins"] += 1
		else:
			outcome = "OPP_WIN"
			quality["opp_wins"] += 1
		if rules.lost_by_chase:
			quality["chase_losses"] += 1
	elif out_i == MangqiWinCondition.Outcome.BLACK_WIN:
		if rules.player_color == MangqiPiece.ColorSide.BLACK:
			outcome = "PLAYER_WIN"
			quality["player_wins"] += 1
		else:
			outcome = "OPP_WIN"
			quality["opp_wins"] += 1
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
		"passes": passes,
		"player_crossed": player_crossed,
		"opp_crossed": opp_crossed,
		"flags": flags,
		"notes": notes,
		"player_left": rules.board.count_pieces(rules.player_color) if rules.colors_assigned else -1,
		"opp_left": rules.board.count_pieces(rules.opponent_color) if rules.colors_assigned else -1,
	}

func _has_crossed(rules: MangqiFourMatchRules, side: int) -> bool:
	# Cleared at least one half of opponent pieces and has a piece on the other half.
	var left_clear: bool = rules.half_cleared_for(side, MangqiFourMatchRules.Half.LEFT)
	var right_clear: bool = rules.half_cleared_for(side, MangqiFourMatchRules.Half.RIGHT)
	if not left_clear and not right_clear:
		return false
	# Piece on the half that was "foreign" — if left clear, look for piece on right, etc.
	# Simpler: any own piece on both halves.
	var on_left := false
	var on_right := false
	for x in MangqiFourMatchRules.LEFT_COLS:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = rules.board.get_piece(x, y)
			if p != null and p.is_on_board and int(p.color) == side:
				on_left = true
	for x2 in MangqiFourMatchRules.RIGHT_COLS:
		for y2 in MangqiBoard.HEIGHT:
			var p2: MangqiPiece = rules.board.get_piece(x2, y2)
			if p2 != null and p2.is_on_board and int(p2.color) == side:
				on_right = true
	return on_left and on_right and (left_clear or right_clear)

func _analyze(rules: MangqiFourMatchRules, legal: Array, move: MangqiMove, side: int,
		flags: Dictionary, notes: Array, ply: int) -> void:
	var hang_before: int = MangqiAiEval.hanging_own_value(rules.board, side)
	if move.is_flip:
		if hang_before >= MangqiAiEval.material_value(MangqiPiece.Type.HORSE):
			flags["flip_while_hang"] += 1
			if notes.size() < 4:
				notes.append("ply%d 被掛仍翻 hang=%d" % [ply, hang_before])
		return
	var best_safe := -1
	var chose_gain := MangqiAiEval.capture_gain(rules.board, move)
	var any_safe := false
	for m in legal:
		if m == null or m.is_flip:
			continue
		var g: int = MangqiAiEval.capture_gain(rules.board, m)
		if g <= 0 and not m.is_capture:
			continue
		var free: bool = MangqiAiEval.gives_free_capture(rules.board, m, side)
		var net: int = MangqiAiEval.net_trade(rules.board, m, side)
		if not free and net >= 0 and g > 0:
			any_safe = true
			if g > best_safe:
				best_safe = g
	if any_safe and chose_gain <= 0:
		flags["missed_safe_cap"] += 1
		if notes.size() < 5:
			notes.append("ply%d 有安全吃不吃 best=%d" % [ply, best_safe])
	elif any_safe and chose_gain > 0 and best_safe - chose_gain >= 24:
		flags["suboptimal_capture"] += 1
	var sim: MangqiBoard = MangqiAiEval.simulate_move(rules.board, move, side)
	if MangqiAiEval.is_under_attack(sim, move.to_x, move.to_y, side):
		var landed: MangqiPiece = sim.get_piece(move.to_x, move.to_y)
		var gain: int = MangqiAiEval.capture_gain(rules.board, move)
		var land_v: int = MangqiAiEval.material_value(landed.type) if landed != null else 0
		if gain - land_v <= 0:
			flags["post_hang"] += 1
			if notes.size() < 6:
				notes.append("ply%d 著後送子 net=%d" % [ply, gain - land_v])
