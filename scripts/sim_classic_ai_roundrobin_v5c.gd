## Headless: classic AI round-robin V5c — GPT／Grok／Sai／Gemini／難度1–5（無豆包）
## Sai≥10→Grok(Mid); C(9,2)=36 pairs × 2 games = 72. No self-play.
## Elo fields = display-only（DIFF 佔位）；勿改既有四檔數字。
## SMOKE_AI_RR_V5C_OK
extends SceneTree

const MAX_PLIES: int = 400
const GAMES_PER_PAIR: int = 2
const OUT_PATH := "/workspace/mangqi-godot/Docs/sim_classic_ai_roundrobin_v5c.json"
const LOG_PATH := "/workspace/mangqi-godot/Docs/sim_classic_ai_roundrobin_v5c.log"

## id, label, elo
const TIERS: Array = [
	{"id": "easy", "label": "GPT", "elo": 1400},
	{"id": "mid", "label": "Grok", "elo": 1600},
	{"id": "sai", "label": "Sai", "elo": 1100},
	{"id": "gemini", "label": "Gemini", "elo": 1200},
	{"id": "diff1", "label": "難度1", "elo": 1000},
	{"id": "diff2", "label": "難度2", "elo": 1150},
	{"id": "diff3", "label": "難度3", "elo": 1300},
	{"id": "diff4", "label": "難度4", "elo": 1450},
	{"id": "diff5", "label": "難度5", "elo": 1550},
]

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SIM_CLASSIC_AI_RR_V5C_BEGIN")
	var n: int = TIERS.size()
	var stats: Dictionary = {}
	for t in TIERS:
		stats[t["id"]] = {
			"id": t["id"],
			"label": t["label"],
			"elo": t["elo"],
			"wins": 0,
			"losses": 0,
			"draws": 0,
			"timeouts": 0,
			"games": 0,
			"win_rate": 0.0,
			"plies_sum": 0,
		}

	var pairs: Array = []
	var pair_idx: int = 0
	var seed_base: int = 26000
	for i in n:
		for j in range(i + 1, n):
			var a: Dictionary = TIERS[i]
			var b: Dictionary = TIERS[j]
			var pair_games: Array = []
			# Games: A red then B red (紅黑交替 ×2)
			for g in GAMES_PER_PAIR:
				var a_is_red: bool = (g % 2 == 0)
				var seed_g: int = seed_base + pair_idx * 200 + g * 97
				var rep := _play_one(str(a["id"]), str(b["id"]), seed_g, a_is_red)
				rep["red"] = a["id"] if a_is_red else b["id"]
				rep["black"] = b["id"] if a_is_red else a["id"]
				rep["pair"] = "%s_vs_%s" % [a["id"], b["id"]]
				pair_games.append(rep)
				_accumulate(stats, str(a["id"]), str(b["id"]), rep)
				print(
					"P%d G%d %s(R) vs %s(B) seed=%d plies=%d winner=%s reason=%s" % [
						pair_idx + 1, g + 1,
						rep["red"], rep["black"], seed_g,
						rep["plies"], rep["winner"], rep["end_reason"]
					]
				)
			var a_w := 0
			var b_w := 0
			var draws_p := 0
			var timeouts_p := 0
			var plies_sum_p := 0
			for pg in pair_games:
				plies_sum_p += int(pg["plies"])
				var ww: String = str(pg["winner"])
				if ww == "timeout":
					timeouts_p += 1
				elif ww == "draw":
					draws_p += 1
				elif ww == str(a["id"]):
					a_w += 1
				elif ww == str(b["id"]):
					b_w += 1
				else:
					timeouts_p += 1
			var avg_p: float = float(plies_sum_p) / float(pair_games.size()) if pair_games.size() > 0 else 0.0
			var pair_summary := {
				"a": a["id"],
				"b": b["id"],
				"a_label": a["label"],
				"b_label": b["label"],
				"a_wins": a_w,
				"b_wins": b_w,
				"draws": draws_p,
				"timeouts": timeouts_p,
				"avg_plies": avg_p,
				"games": pair_games,
			}
			pairs.append(pair_summary)
			print(
				"PAIR_DONE %s vs %s  A_W-B_W-D-T=%d-%d-%d-%d avg_plies=%.1f" % [
					a["label"], b["label"], a_w, b_w, draws_p, timeouts_p, avg_p
				]
			)
			pair_idx += 1

	for tid in stats.keys():
		var s: Dictionary = stats[tid]
		var played: int = int(s["games"])
		if played > 0:
			# win_rate = wins / (wins+losses+draws); timeouts counted in games but not as W/L/D
			var decided: int = int(s["wins"]) + int(s["losses"]) + int(s["draws"])
			if decided > 0:
				s["win_rate"] = float(s["wins"]) / float(decided)
			else:
				s["win_rate"] = 0.0
			s["avg_plies"] = float(s["plies_sum"]) / float(played)
		else:
			s["avg_plies"] = 0.0

	var ranking: Array = _rank(stats)

	var timeout_games: int = 0
	var timeout_lead2: int = 0
	var timeout_lead1: int = 0
	for ps_x in pairs:
		for g_x in ps_x["games"]:
			if str(g_x["winner"]) == "timeout" or str(g_x["end_reason"]) == "timeout":
				timeout_games += 1
				var lead_abs: int = absi(int(g_x["red_left"]) - int(g_x["black_left"]))
				if lead_abs >= 2:
					timeout_lead2 += 1
				if lead_abs >= 1:
					timeout_lead1 += 1
	var total_games_n: int = pair_idx * GAMES_PER_PAIR
	var timeout_rate: float = float(timeout_games) / float(total_games_n) if total_games_n > 0 else 0.0
	var lead2_share: float = float(timeout_lead2) / float(timeout_games) if timeout_games > 0 else 0.0
	print("TIMEOUT_SUMMARY games=%d/%d rate=%.3f lead2=%d (%.3f) lead1=%d" % [
		timeout_games, total_games_n, timeout_rate, timeout_lead2, lead2_share, timeout_lead1
	])
	print("V5_BASELINE timeout_rate=0.486 lead2_share=0.714")

	var root := {
		"label": "經典盲棋 AI 循環對戰 V5c",
		"tiers": TIERS,
		"games_per_pair": GAMES_PER_PAIR,
		"total_pairs": pair_idx,
		"total_games": pair_idx * GAMES_PER_PAIR,
		"max_plies": MAX_PLIES,
		"stats": stats,
		"pairs": pairs,
		"ranking": ranking,
		"timeout_games": timeout_games,
		"timeout_rate": timeout_rate,
		"timeout_lead2": timeout_lead2,
		"timeout_lead2_share": lead2_share,
		"timeout_lead1": timeout_lead1,
		"v5_baseline": {"timeout_rate": 0.486, "lead2_share": 0.714, "timeout_games": 35, "total_games": 72},
		"smoke": "SMOKE_AI_RR_V5C_OK",
	}
	var f := FileAccess.open(OUT_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(root, "\t"))
		f.close()
		print("WROTE ", OUT_PATH)
	else:
		push_error("FAIL write " + OUT_PATH)

	var log_lines: PackedStringArray = PackedStringArray()
	log_lines.append("經典盲棋 AI 循環對戰 V5c")
	log_lines.append("games_per_pair=%d total_games=%d" % [GAMES_PER_PAIR, pair_idx * GAMES_PER_PAIR])
	log_lines.append("--- PAIRS ---")
	for ps in pairs:
		log_lines.append(
			"%s vs %s  A_W-B_W-D-T=%d-%d-%d-%d avg_plies=%.1f" % [
				ps["a_label"], ps["b_label"],
				ps["a_wins"], ps["b_wins"], ps["draws"], ps["timeouts"], ps["avg_plies"]
			]
		)
	log_lines.append("--- STATS ---")
	for tid in ranking:
		var sL: Dictionary = stats[tid]
		log_lines.append(
			"%s (%s): W-L-D-T=%d-%d-%d-%d games=%d win_rate=%.3f avg_plies=%.1f elo_display=%d" % [
				sL["label"], tid,
				sL["wins"], sL["losses"], sL["draws"], sL["timeouts"],
				sL["games"], sL["win_rate"], sL["avg_plies"], sL["elo"]
			]
		)
	log_lines.append("--- RANKING ---")
	log_lines.append(str(ranking))
	log_lines.append("TIMEOUT_SUMMARY games=%d/%d rate=%.3f lead2_share=%.3f" % [
		timeout_games, total_games_n, timeout_rate, lead2_share
	])
	log_lines.append("SMOKE_AI_RR_V5C_OK")
	var fl := FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if fl:
		fl.store_string("\n".join(log_lines) + "\n")
		fl.close()
		print("WROTE ", LOG_PATH)

	print("--- PAIRS ---")
	for ps2 in pairs:
		print(
			"%s vs %s  A_W-B_W-D-T=%d-%d-%d-%d avg_plies=%.1f" % [
				ps2["a_label"], ps2["b_label"],
			ps2["a_wins"], ps2["b_wins"], ps2["draws"], ps2["timeouts"], ps2["avg_plies"]
			]
		)
	print("--- STATS ---")
	for tid in ranking:
		var s2: Dictionary = stats[tid]
		print(
			"%s (%s): W-L-D-T=%d-%d-%d-%d games=%d win_rate=%.3f avg_plies=%.1f" % [
				s2["label"], tid,
				s2["wins"], s2["losses"], s2["draws"], s2["timeouts"],
				s2["games"], s2["win_rate"], s2["avg_plies"]
			]
		)
	print("--- RANKING ---")
	print(ranking)
	print("SMOKE_AI_RR_V5C_OK")
	quit(0)

func _accumulate(stats: Dictionary, a_id: String, b_id: String, rep: Dictionary) -> void:
	var w: String = str(rep["winner"])
	stats[a_id]["games"] += 1
	stats[b_id]["games"] += 1
	stats[a_id]["plies_sum"] += int(rep["plies"])
	stats[b_id]["plies_sum"] += int(rep["plies"])
	if w == "timeout":
		stats[a_id]["timeouts"] += 1
		stats[b_id]["timeouts"] += 1
		return
	if w == "draw":
		stats[a_id]["draws"] += 1
		stats[b_id]["draws"] += 1
		return
	# winner is a_id or b_id
	if w == a_id:
		stats[a_id]["wins"] += 1
		stats[b_id]["losses"] += 1
	elif w == b_id:
		stats[b_id]["wins"] += 1
		stats[a_id]["losses"] += 1
	else:
		# unexpected
		stats[a_id]["timeouts"] += 1
		stats[b_id]["timeouts"] += 1

func _rank(stats: Dictionary) -> Array:
	var ids: Array = stats.keys()
	ids.sort_custom(func(x, y):
		var sx: Dictionary = stats[x]
		var sy: Dictionary = stats[y]
		# Primary: wins desc; then win_rate; then fewer losses; then fewer timeouts
		if int(sx["wins"]) != int(sy["wins"]):
			return int(sx["wins"]) > int(sy["wins"])
		if float(sx["win_rate"]) != float(sy["win_rate"]):
			return float(sx["win_rate"]) > float(sy["win_rate"])
		if int(sx["losses"]) != int(sy["losses"]):
			return int(sx["losses"]) < int(sy["losses"])
		if int(sx["timeouts"]) != int(sy["timeouts"]):
			return int(sx["timeouts"]) < int(sy["timeouts"])
		return int(sx["elo"]) > int(sy["elo"])
	)
	return ids

func _make_ai(tier_id: String, rng: RandomNumberGenerator):
	match tier_id:
		"easy":
			return MangqiEasyAi.new(rng)
		"mid":
			return MangqiMidAi.new(rng)
		"sai":
			var sai := MangqiSaiAi.new(rng)
			sai.reset_script()
			return sai
		"doubao":
			return MangqiDoubaoAi.new(rng)
		"gemini":
			return MangqiGeminiAi.new(rng)
		"diff1":
			return MangqiScaledAi.new(rng, 1)
		"diff2":
			return MangqiScaledAi.new(rng, 2)
		"diff3":
			return MangqiScaledAi.new(rng, 3)
		"diff4":
			return MangqiScaledAi.new(rng, 4)
		"diff5":
			return MangqiScaledAi.new(rng, 5)
		_:
			return MangqiEasyAi.new(rng)

func _needs_chase(tier_id: String) -> bool:
	return tier_id in ["sai", "doubao", "gemini"]

func _choose(ai, tier_id: String, board: MangqiBoard, side: MangqiPiece.ColorSide, chase: MangqiChaseDelay) -> MangqiMove:
	if _needs_chase(tier_id):
		return ai.choose_move(board, side, chase)
	return ai.choose_move(board, side)

func _play_one(a_id: String, b_id: String, seed_g: int, a_is_red: bool) -> Dictionary:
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

	var flips := 0
	var caps := 0
	var quiets := 0
	var guard := 0
	var end_reason := "timeout"
	var noncap_streak := 0
	var last_move: MangqiMove = null

	var open_legal: Array = rules.get_legal_moves()
	if open_legal.is_empty():
		return _pack(rules, red_id, black_id, MangqiWinCondition.Outcome.NONE, "timeout", false, 0, 0, 0)

	var open: MangqiMove = open_legal[rng.randi_range(0, open_legal.size() - 1)]
	rules.try_play_move(open)
	last_move = MangqiMove.new(open.from_x, open.from_y, open.to_x, open.to_y, open.is_flip, open.is_capture)
	flips += 1
	guard = 1
	# Opening ply count if first flip reveals their color (Sai／Grok moves_made)
	if open.is_flip:
		var revealed: MangqiPiece = rules.board.get_piece(open.from_x, open.from_y)
		if revealed != null:
			if int(revealed.color) == int(MangqiPiece.ColorSide.RED):
				if red_id == "sai":
					(red_ai as MangqiSaiAi).moves_made = 1
				elif red_id == "mid":
					(red_ai as MangqiMidAi).moves_made = 1
				elif red_id.begins_with("diff") and red_ai is MangqiScaledAi:
					(red_ai as MangqiScaledAi).moves_made = 1
			elif int(revealed.color) == int(MangqiPiece.ColorSide.BLACK):
				if black_id == "sai":
					(black_ai as MangqiSaiAi).moves_made = 1
				elif black_id == "mid":
					(black_ai as MangqiMidAi).moves_made = 1
				elif black_id.begins_with("diff") and black_ai is MangqiScaledAi:
					(black_ai as MangqiScaledAi).moves_made = 1

	while rules.get_outcome() == MangqiWinCondition.Outcome.NONE and guard < MAX_PLIES:
		var side: MangqiPiece.ColorSide = rules.side_to_move
		var legal: Array = rules.get_legal_moves()
		if legal.is_empty():
			end_reason = "no_move"
			var opp_win: int = (
				MangqiWinCondition.Outcome.BLACK_WIN
				if side == MangqiPiece.ColorSide.RED
				else MangqiWinCondition.Outcome.RED_WIN
			)
			return _pack(rules, red_id, black_id, opp_win, end_reason, false, flips, caps, quiets)

		var is_red_turn: bool = (side == MangqiPiece.ColorSide.RED)
		var cur_id: String = red_id if is_red_turn else black_id
		var cur_ai = red_ai if is_red_turn else black_ai
		var move: MangqiMove = null
		if cur_id == "sai":
			(cur_ai as MangqiSaiAi).last_opp_move = last_move
		move = _choose(cur_ai, cur_id, rules.board, side, rules.chase_delay)
		if move == null:
			end_reason = "no_move"
			var opp_win2: int = (
				MangqiWinCondition.Outcome.BLACK_WIN
				if side == MangqiPiece.ColorSide.RED
				else MangqiWinCondition.Outcome.RED_WIN
			)
			return _pack(rules, red_id, black_id, opp_win2, end_reason, false, flips, caps, quiets)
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
		last_move = MangqiMove.new(move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture)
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
		var rl: int = rules.board.count_pieces(MangqiPiece.ColorSide.RED)
		var bl: int = rules.board.count_pieces(MangqiPiece.ColorSide.BLACK)
		if rl <= 3 and bl <= 3 and noncap_streak >= 60:
			end_reason = "draw"
			return _pack(rules, red_id, black_id, MangqiWinCondition.Outcome.DRAW, "draw", false, flips, caps, quiets)

	var out_i: int = rules.get_outcome()
	if out_i == MangqiWinCondition.Outcome.NONE:
		end_reason = "timeout"
	elif rules.lost_by_chase:
		end_reason = "chase"
	elif out_i == MangqiWinCondition.Outcome.DRAW:
		end_reason = "draw"
	else:
		end_reason = "wipe"
	return _pack(rules, red_id, black_id, out_i, end_reason, rules.lost_by_chase, flips, caps, quiets)

func _pack(rules: MangqiMatchRules, red_id: String, black_id: String, out_i: int, end_reason: String,
		lost_by_chase: bool, flips: int, caps: int, quiets: int) -> Dictionary:
	var winner := "timeout"
	if out_i == MangqiWinCondition.Outcome.DRAW:
		winner = "draw"
	elif out_i == MangqiWinCondition.Outcome.RED_WIN:
		winner = red_id
	elif out_i == MangqiWinCondition.Outcome.BLACK_WIN:
		winner = black_id
	elif end_reason == "timeout":
		winner = "timeout"
	return {
		"plies": rules.plies_played,
		"winner": winner,
		"end_reason": end_reason,
		"lost_by_chase": lost_by_chase,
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
