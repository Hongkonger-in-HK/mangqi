## Replay RR V9 Sai's 1 draw + 3 timeouts; dump end piece inventory.
## seed_base=39000; seed=seed_base+pair_idx*200+g*97; g0 a_is_red=true
## Wire like sim_classic_ai_roundrobin_v9._play_one (_needs_chase: sai only).
extends SceneTree

const MAX_PLIES: int = 400

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("DUMP_RR_V9_SAI_DRAW_TIMEOUTS_BEGIN")
	# pair_idx 1 easy_vs_sai
	_replay("G1 GPT紅 vs Sai黑", 1, 0, 39200, true, "easy", "sai", "draw", 342, 3, 3, 0)
	_replay("G2 Sai紅 vs GPT黑", 1, 1, 39297, false, "easy", "sai", "timeout", 400, 2, 4, 0)
	# pair_idx 5 mid_vs_sai
	_replay("G3 Grok紅 vs Sai黑", 5, 0, 40000, true, "mid", "sai", "timeout", 400, 8, 3, 7)
	# pair_idx 9 sai_vs_diff1
	_replay("G4 難1紅 vs Sai黑", 9, 1, 40897, false, "sai", "diff1", "timeout", 400, 9, 15, 6)
	print("DUMP_RR_V9_SAI_DRAW_TIMEOUTS_OK")
	quit(0)

func _replay(title: String, pair_idx: int, g: int, seed_g: int, a_is_red: bool,
		a_id: String, b_id: String, expect_winner: String, expect_plies: int,
		expect_red_left: int, expect_black_left: int, expect_dark: int) -> void:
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
	var draw_detail := ""

	var open_legal: Array = rules.get_legal_moves()
	var open: MangqiMove = open_legal[rng.randi_range(0, open_legal.size() - 1)]
	rules.try_play_move(open)
	last_move = MangqiMove.new(open.from_x, open.from_y, open.to_x, open.to_y, open.is_flip, open.is_capture)
	flips += 1
	guard = 1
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
			break
		var is_red_turn: bool = (side == MangqiPiece.ColorSide.RED)
		var cur_id: String = red_id if is_red_turn else black_id
		var cur_ai = red_ai if is_red_turn else black_ai
		if cur_id == "sai":
			(cur_ai as MangqiSaiAi).last_opp_move = last_move
		var move: MangqiMove = _choose(cur_ai, cur_id, rules.board, side, rules.chase_delay)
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
			draw_detail = "sim_force_draw: both<=3 and noncap_streak>=60 (streak=%d R=%d B=%d)" % [noncap_streak, rl, bl]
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
		draw_detail = "rules_outcome_DRAW (likely forced 40-no-capture×3 / wipe-empty)"
	else:
		end_reason = "wipe"

	var winner := "timeout"
	if out_i == MangqiWinCondition.Outcome.DRAW or end_reason == "draw":
		winner = "draw"
	elif out_i == MangqiWinCondition.Outcome.RED_WIN:
		winner = red_id
	elif out_i == MangqiWinCondition.Outcome.BLACK_WIN:
		winner = black_id

	var red_left: int = rules.board.count_pieces(MangqiPiece.ColorSide.RED)
	var black_left: int = rules.board.count_pieces(MangqiPiece.ColorSide.BLACK)
	var dark_left: int = MangqiAiEval.count_dark(rules.board)
	var plies: int = rules.plies_played

	var match_ok: bool = (winner == expect_winner and plies == expect_plies \
			and red_left == expect_red_left and black_left == expect_black_left \
			and dark_left == expect_dark)

	var red_inv := _inventory(rules.board, MangqiPiece.ColorSide.RED)
	var black_inv := _inventory(rules.board, MangqiPiece.ColorSide.BLACK)
	var red_label := _label(red_id)
	var black_label := _label(black_id)

	print("==== ", title)
	print(
		"pair_idx=%d g=%d seed=%d a_is_red=%s red=%s black=%s plies=%d winner=%s reason=%s flips=%d caps=%d quiets=%d noncap_streak=%d red_left=%d black_left=%d dark=%d chase_warn=%d lost_by_chase=%s MATCH_JSON=%s"
		% [pair_idx, g, seed_g, str(a_is_red), red_id, black_id, plies, winner, end_reason,
			flips, caps, quiets, noncap_streak, red_left, black_left, dark_left,
			rules.chase_delay.warning_count, str(rules.lost_by_chase), str(match_ok)]
	)
	if draw_detail != "":
		print("DRAW_DETAIL ", draw_detail)
	print(
		"%s(紅) total=%d dark=%d by_type=%s revealed=%s cells=%s"
		% [red_label, red_inv["total"], red_inv["dark"], str(red_inv["by_type"]), str(red_inv["revealed"]), str(red_inv["cells"])]
	)
	print(
		"%s(黑) total=%d dark=%d by_type=%s revealed=%s cells=%s"
		% [black_label, black_inv["total"], black_inv["dark"], str(black_inv["by_type"]), str(black_inv["revealed"]), str(black_inv["cells"])]
	)
	# Sai-centric lead
	var sai_side: MangqiPiece.ColorSide = MangqiPiece.ColorSide.RED if red_id == "sai" else MangqiPiece.ColorSide.BLACK
	var opp_side: MangqiPiece.ColorSide = MangqiPiece.ColorSide.BLACK if sai_side == MangqiPiece.ColorSide.RED else MangqiPiece.ColorSide.RED
	var sai_inv := _inventory(rules.board, sai_side)
	var opp_inv := _inventory(rules.board, opp_side)
	var opp_id: String = black_id if red_id == "sai" else red_id
	print(
		"LEAD Sai−%s = %d  Sai_types=%s  Opp_types=%s"
		% [_label(opp_id), int(sai_inv["total"]) - int(opp_inv["total"]), str(sai_inv["by_type"]), str(opp_inv["by_type"])]
	)

func _label(id: String) -> String:
	match id:
		"easy":
			return "GPT"
		"mid":
			return "Grok"
		"sai":
			return "Sai"
		"diff1":
			return "難1"
		"diff3":
			return "難3"
		"diff5":
			return "難5"
		_:
			return id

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
		"diff1":
			return MangqiScaledAi.new(rng, 1)
		"diff3":
			return MangqiScaledAi.new(rng, 3)
		"diff5":
			return MangqiScaledAi.new(rng, 5)
		_:
			return MangqiEasyAi.new(rng)

func _needs_chase(tier_id: String) -> bool:
	# Exact V9: only sai／doubao／gemini (DIFF chase optional in Scaled but RR V9 did not pass it)
	return tier_id in ["sai", "doubao", "gemini"]

func _choose(ai, tier_id: String, board: MangqiBoard, side: MangqiPiece.ColorSide, chase: MangqiChaseDelay) -> MangqiMove:
	if _needs_chase(tier_id):
		return ai.choose_move(board, side, chase)
	return ai.choose_move(board, side)

func _move_in(legal: Array, move: MangqiMove) -> bool:
	for m in legal:
		if m.from_x == move.from_x and m.from_y == move.from_y \
				and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
			return true
	return false

func _inventory(board: MangqiBoard, side: MangqiPiece.ColorSide) -> Dictionary:
	var names := {
		MangqiPiece.Type.GENERAL: "將",
		MangqiPiece.Type.CHARIOT: "車",
		MangqiPiece.Type.HORSE: "馬",
		MangqiPiece.Type.CANNON: "炮",
		MangqiPiece.Type.ADVISOR: "士",
		MangqiPiece.Type.ELEPHANT: "象",
		MangqiPiece.Type.SOLDIER: "卒",
	}
	var order: Array = ["將", "車", "馬", "炮", "士", "象", "卒"]
	var revealed := {}
	var by_type := {}
	var dark := 0
	var total := 0
	var cells: Array = []
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or p.color != side:
				continue
			total += 1
			var nm: String = names.get(p.type, "?")
			by_type[nm] = int(by_type.get(nm, 0)) + 1
			if not p.is_revealed:
				dark += 1
				cells.append("%s暗@%d,%d" % [nm, x, y])
			else:
				revealed[nm] = int(revealed.get(nm, 0)) + 1
				cells.append("%s@%d,%d" % [nm, x, y])
	var ordered := {}
	for nm2 in order:
		if by_type.has(nm2):
			ordered[nm2] = by_type[nm2]
	return {"total": total, "dark": dark, "revealed": revealed, "by_type": ordered, "cells": cells}
