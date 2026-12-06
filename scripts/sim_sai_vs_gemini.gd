## Headless: classic MangqiSaiAi vs MangqiGeminiAi — 10 games, alternate colors.
extends SceneTree

const GAMES: int = 10
const MAX_PLIES: int = 400
const OUT_PATH := "/workspace/mangqi-godot/Docs/sim_sai_vs_gemini.json"

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SIM_SAI_VS_GEMINI_BEGIN")
	var summary := {
		"sai_wins": 0,
		"gemini_wins": 0,
		"draws": 0,
		"timeouts": 0,
		"chase_losses": 0,  # games ended by chase-3 (loser counted in wins)
		"no_move_ends": 0,  # 斷步：一方無合法著
		"wipe_ends": 0,
		"plies_sum": 0,
		"games": [],
	}
	for g in GAMES:
		# Alternate: even → Sai Red / Gemini Black; odd → Gemini Red / Sai Black
		var sai_is_red: bool = (g % 2 == 0)
		var seed_g: int = 8800 + g * 97
		var rep := _play_one(seed_g, sai_is_red)
		summary["games"].append(rep)
		summary["plies_sum"] += int(rep["plies"])
		match str(rep["winner"]):
			"sai":
				summary["sai_wins"] += 1
			"gemini":
				summary["gemini_wins"] += 1
			"draw":
				summary["draws"] += 1
			"timeout":
				summary["timeouts"] += 1
		if rep["lost_by_chase"]:
			summary["chase_losses"] += 1
		if rep["end_reason"] == "no_move":
			summary["no_move_ends"] += 1
		if rep["end_reason"] == "wipe":
			summary["wipe_ends"] += 1
		print("G%d seed=%d sai_color=%s plies=%d winner=%s reason=%s chase=%s red_left=%d black_left=%d" % [
			g + 1, seed_g, "RED" if sai_is_red else "BLACK",
			rep["plies"], rep["winner"], rep["end_reason"], rep["lost_by_chase"],
			rep["red_left"], rep["black_left"]
		])
	summary["avg_plies"] = float(summary["plies_sum"]) / float(GAMES)
	print("--- SUMMARY ---")
	print("sai_wins=", summary["sai_wins"], " gemini_wins=", summary["gemini_wins"],
		" draws=", summary["draws"], " timeouts=", summary["timeouts"])
	print("chase_losses=", summary["chase_losses"], " no_move(斷步)=", summary["no_move_ends"],
		" wipe=", summary["wipe_ends"], " avg_plies=", summary["avg_plies"])
	var f := FileAccess.open(OUT_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(summary, "\t"))
		f.close()
		print("WROTE ", OUT_PATH)
	print("SIM_SAI_VS_GEMINI_OK")
	quit(0)

func _play_one(seed_g: int, sai_is_red: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_g
	var rules := MangqiMatchRules.new()
	rules.start_new_match(rng)

	var rng_sai := RandomNumberGenerator.new()
	rng_sai.seed = seed_g + 11
	var rng_gem := RandomNumberGenerator.new()
	rng_gem.seed = seed_g + 22
	var sai := MangqiSaiAi.new(rng_sai)
	sai.reset_script()
	var gem := MangqiGeminiAi.new(rng_gem)

	var flips := 0
	var caps := 0
	var quiets := 0
	var guard := 0
	var end_reason := "timeout"
	var noncap_streak := 0

	# Opening flip: random legal (color assignment).
	var open_legal: Array = rules.get_legal_moves()
	if open_legal.is_empty():
		return _pack(rules, sai_is_red, "timeout", "timeout", false, 0, 0, 0)
	var open: MangqiMove = open_legal[rng.randi_range(0, open_legal.size() - 1)]
	rules.try_play_move(open)
	flips += 1
	guard = 1
	if open.is_flip:
		var revealed: MangqiPiece = rules.board.get_piece(open.from_x, open.from_y)
		if revealed != null and int(revealed.color) == int(MangqiPiece.ColorSide.RED) and sai_is_red:
			sai.moves_made = 1
		elif revealed != null and int(revealed.color) == int(MangqiPiece.ColorSide.BLACK) and not sai_is_red:
			sai.moves_made = 1

	while rules.get_outcome() == MangqiWinCondition.Outcome.NONE and guard < MAX_PLIES:
		var side: MangqiPiece.ColorSide = rules.side_to_move
		var legal: Array = rules.get_legal_moves()
		if legal.is_empty():
			# 斷步：無合法著 → 對方勝
			end_reason = "no_move"
			var opp_win: int = (
				MangqiWinCondition.Outcome.BLACK_WIN
				if side == MangqiPiece.ColorSide.RED
				else MangqiWinCondition.Outcome.RED_WIN
			)
			# Force outcome for packing without mutating rules mid-loop awkwardly
			return _pack_forced(rules, sai_is_red, opp_win, end_reason, false, flips, caps, quiets)
		var use_sai: bool = (side == MangqiPiece.ColorSide.RED and sai_is_red) \
			or (side == MangqiPiece.ColorSide.BLACK and not sai_is_red)
		var move: MangqiMove = null
		if use_sai:
			move = sai.choose_move(rules.board, side, rules.chase_delay)
		else:
			move = gem.choose_move(rules.board, side, rules.chase_delay)
		if move == null:
			end_reason = "no_move"
			var opp_win2: int = (
				MangqiWinCondition.Outcome.BLACK_WIN
				if side == MangqiPiece.ColorSide.RED
				else MangqiWinCondition.Outcome.RED_WIN
			)
			return _pack_forced(rules, sai_is_red, opp_win2, end_reason, false, flips, caps, quiets)
		if not _move_in(legal, move):
			var alt: MangqiMove = null
			for m in legal:
				if m.from_x == move.from_x and m.from_y == move.from_y \
						and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
					alt = m
					break
			move = alt if alt != null else legal[rng.randi_range(0, legal.size() - 1)]
		if not rules.try_play_move(move):
			end_reason = "apply_fail"
			break
		if move.is_flip:
			flips += 1
			noncap_streak += 1
		elif move.is_capture:
			caps += 1
			noncap_streak = 0
		else:
			quiets += 1
			noncap_streak += 1
		guard += 1
		# 殘局無進展：雙方各 ≤3 子且連續 60 著無吃 → 和
		var rl: int = rules.board.count_pieces(MangqiPiece.ColorSide.RED)
		var bl: int = rules.board.count_pieces(MangqiPiece.ColorSide.BLACK)
		if rl <= 3 and bl <= 3 and noncap_streak >= 60:
			end_reason = "draw"
			return _pack_forced(rules, sai_is_red, MangqiWinCondition.Outcome.DRAW, "draw", false, flips, caps, quiets)

	var out_i: int = rules.get_outcome()
	if out_i == MangqiWinCondition.Outcome.NONE:
		end_reason = "timeout"
	elif rules.lost_by_chase:
		end_reason = "chase"
	elif out_i == MangqiWinCondition.Outcome.DRAW:
		end_reason = "draw"
	else:
		end_reason = "wipe"
	return _pack_forced(rules, sai_is_red, out_i, end_reason, rules.lost_by_chase, flips, caps, quiets)

func _pack_forced(rules: MangqiMatchRules, sai_is_red: bool, out_i: int, end_reason: String,
		lost_by_chase: bool, flips: int, caps: int, quiets: int) -> Dictionary:
	var winner := "timeout"
	if out_i == MangqiWinCondition.Outcome.DRAW:
		winner = "draw"
	elif out_i == MangqiWinCondition.Outcome.RED_WIN:
		winner = "sai" if sai_is_red else "gemini"
	elif out_i == MangqiWinCondition.Outcome.BLACK_WIN:
		winner = "sai" if not sai_is_red else "gemini"
	elif end_reason == "timeout":
		winner = "timeout"
	return {
		"plies": rules.plies_played,
		"winner": winner,
		"end_reason": end_reason,
		"lost_by_chase": lost_by_chase,
		"sai_is_red": sai_is_red,
		"flips": flips,
		"captures": caps,
		"quiets": quiets,
		"red_left": rules.board.count_pieces(MangqiPiece.ColorSide.RED),
		"black_left": rules.board.count_pieces(MangqiPiece.ColorSide.BLACK),
		"dark_left": MangqiAiEval.count_dark(rules.board),
	}

func _pack(rules: MangqiMatchRules, sai_is_red: bool, winner: String, end_reason: String,
		lost_by_chase: bool, flips: int, caps: int, quiets: int) -> Dictionary:
	return {
		"plies": rules.plies_played,
		"winner": winner,
		"end_reason": end_reason,
		"lost_by_chase": lost_by_chase,
		"sai_is_red": sai_is_red,
		"flips": flips,
		"captures": caps,
		"quiets": quiets,
		"red_left": rules.board.count_pieces(MangqiPiece.ColorSide.RED),
		"black_left": rules.board.count_pieces(MangqiPiece.ColorSide.BLACK),
		"dark_left": MangqiAiEval.count_dark(rules.board),
	}

func _move_in(legal: Array, move: MangqiMove) -> bool:
	for m in legal:
		if m.from_x == move.from_x and m.from_y == move.from_y \
				and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
			return true
	return false
