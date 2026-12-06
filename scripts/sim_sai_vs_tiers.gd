## Headless: MangqiSaiAi vs 低／中／Gemini／豆包 — 各 5 局，交替執色。
extends SceneTree

const GAMES_PER_TIER: int = 5
const MAX_PLIES: int = 400
const OUT_PATH := "/workspace/mangqi-godot/Docs/sim_sai_vs_tiers.json"

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SIM_SAI_VS_TIERS_BEGIN")
	var tiers: Array = [
		{"id": "easy", "label": "低"},
		{"id": "mid", "label": "Grok"},
		{"id": "gemini", "label": "Gemini"},
		{"id": "doubao", "label": "豆包"},
	]
	var root := {"tiers": {}, "games_per_tier": GAMES_PER_TIER}
	for ti in tiers.size():
		var t: Dictionary = tiers[ti]
		var summary := _run_tier(str(t["id"]), str(t["label"]), 9100 + ti * 1000)
		root["tiers"][t["id"]] = summary
		print("--- TIER ", t["label"], " ---")
		print(
			"sai=", summary["sai_wins"], " opp=", summary["opp_wins"],
			" draws=", summary["draws"], " timeouts=", summary["timeouts"],
			" chase=", summary["chase_losses"], " no_move=", summary["no_move_ends"],
			" wipe=", summary["wipe_ends"], " avg_plies=", summary["avg_plies"]
		)
	var f := FileAccess.open(OUT_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(root, "\t"))
		f.close()
		print("WROTE ", OUT_PATH)
	print("SIM_SAI_VS_TIERS_OK")
	quit(0)

func _run_tier(tier_id: String, tier_label: String, seed_base: int) -> Dictionary:
	var summary := {
		"tier": tier_id,
		"label": tier_label,
		"sai_wins": 0,
		"opp_wins": 0,
		"draws": 0,
		"timeouts": 0,
		"chase_losses": 0,
		"no_move_ends": 0,
		"wipe_ends": 0,
		"plies_sum": 0,
		"avg_plies": 0.0,
		"games": [],
	}
	for g in GAMES_PER_TIER:
		var sai_is_red: bool = (g % 2 == 0)
		var seed_g: int = seed_base + g * 97
		var rep := _play_one(tier_id, seed_g, sai_is_red)
		summary["games"].append(rep)
		summary["plies_sum"] += int(rep["plies"])
		match str(rep["winner"]):
			"sai":
				summary["sai_wins"] += 1
			"opp":
				summary["opp_wins"] += 1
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
		print(
			"T=%s G%d seed=%d sai=%s plies=%d winner=%s reason=%s chase=%s" % [
				tier_label, g + 1, seed_g, "RED" if sai_is_red else "BLACK",
				rep["plies"], rep["winner"], rep["end_reason"], rep["lost_by_chase"]
			]
		)
	summary["avg_plies"] = float(summary["plies_sum"]) / float(GAMES_PER_TIER)
	return summary

func _make_opp(tier_id: String, rng: RandomNumberGenerator):
	match tier_id:
		"easy":
			return MangqiEasyAi.new(rng)
		"mid":
			return MangqiMidAi.new(rng)
		"gemini":
			return MangqiGeminiAi.new(rng)
		"doubao":
			return MangqiDoubaoAi.new(rng)
		_:
			return MangqiEasyAi.new(rng)

func _opp_choose(opp, board: MangqiBoard, side: MangqiPiece.ColorSide, chase: MangqiChaseDelay) -> MangqiMove:
	if opp is MangqiGeminiAi or opp is MangqiDoubaoAi:
		return opp.choose_move(board, side, chase)
	return opp.choose_move(board, side)

func _play_one(tier_id: String, seed_g: int, sai_is_red: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_g
	var rules := MangqiMatchRules.new()
	rules.start_new_match(rng)

	var rng_sai := RandomNumberGenerator.new()
	rng_sai.seed = seed_g + 11
	var rng_opp := RandomNumberGenerator.new()
	rng_opp.seed = seed_g + 22
	var sai := MangqiSaiAi.new(rng_sai)
	sai.reset_script()
	var opp = _make_opp(tier_id, rng_opp)

	var flips := 0
	var caps := 0
	var quiets := 0
	var guard := 0
	var end_reason := "timeout"
	var noncap_streak := 0
	var last_move: MangqiMove = null

	var open_legal: Array = rules.get_legal_moves()
	if open_legal.is_empty():
		return _pack_forced(rules, sai_is_red, MangqiWinCondition.Outcome.NONE, "timeout", false, 0, 0, 0)
	var open: MangqiMove = open_legal[rng.randi_range(0, open_legal.size() - 1)]
	rules.try_play_move(open)
	last_move = MangqiMove.new(open.from_x, open.from_y, open.to_x, open.to_y, open.is_flip, open.is_capture)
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
			end_reason = "no_move"
			var opp_win: int = (
				MangqiWinCondition.Outcome.BLACK_WIN
				if side == MangqiPiece.ColorSide.RED
				else MangqiWinCondition.Outcome.RED_WIN
			)
			return _pack_forced(rules, sai_is_red, opp_win, end_reason, false, flips, caps, quiets)
		var use_sai: bool = (side == MangqiPiece.ColorSide.RED and sai_is_red) \
			or (side == MangqiPiece.ColorSide.BLACK and not sai_is_red)
		var move: MangqiMove = null
		if use_sai:
			sai.last_opp_move = last_move
			move = sai.choose_move(rules.board, side, rules.chase_delay)
		else:
			move = _opp_choose(opp, rules.board, side, rules.chase_delay)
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
		winner = "sai" if sai_is_red else "opp"
	elif out_i == MangqiWinCondition.Outcome.BLACK_WIN:
		winner = "sai" if not sai_is_red else "opp"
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

func _move_in(legal: Array, move: MangqiMove) -> bool:
	for m in legal:
		if m.from_x == move.from_x and m.from_y == move.from_y \
				and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
			return true
	return false
