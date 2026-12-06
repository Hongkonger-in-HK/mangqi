## One-off: replay RR V8 GPT(easy) vs Sai chase-loss games; dump end inventory.
## pair_idx easy-sai = 1; seed_base=38000
## G1: seed=38200 a_is_red=true  → red=easy black=sai
## G2: seed=38297 a_is_red=false → red=sai  black=easy
extends SceneTree

const MAX_PLIES: int = 400

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("DUMP_RR_V8_SAI_GPT_CHASE_LOSSES_BEGIN")
	_replay_game(1, 38200, true, "easy", "sai")
	_replay_game(2, 38297, false, "easy", "sai")
	print("DUMP_RR_V8_SAI_GPT_CHASE_LOSSES_OK")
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

	var flips := 0
	var caps := 0
	var quiets := 0
	var guard := 0
	var end_reason := "timeout"
	var noncap_streak := 0
	var last_move: MangqiMove = null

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
			elif int(revealed.color) == int(MangqiPiece.ColorSide.BLACK):
				if black_id == "sai":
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
		if cur_id == "sai":
			(cur_ai as MangqiSaiAi).last_opp_move = last_move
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

	var red_left: int = rules.board.count_pieces(MangqiPiece.ColorSide.RED)
	var black_left: int = rules.board.count_pieces(MangqiPiece.ColorSide.BLACK)
	var dark_left: int = MangqiAiEval.count_dark(rules.board)
	var chase_warn: int = rules.chase_delay.warning_count
	# Prefer public-ish fields
	var offender_label := "?"
	if rules.lost_by_chase:
		# offender is the side that lost
		if out_i == MangqiWinCondition.Outcome.RED_WIN:
			offender_label = black_id + "(黑)"
		elif out_i == MangqiWinCondition.Outcome.BLACK_WIN:
			offender_label = red_id + "(紅)"

	var sai_side: MangqiPiece.ColorSide = MangqiPiece.ColorSide.BLACK if red_id == "easy" else MangqiPiece.ColorSide.RED
	var gpt_side: MangqiPiece.ColorSide = MangqiPiece.ColorSide.RED if red_id == "easy" else MangqiPiece.ColorSide.BLACK
	var sai_inv := _inventory(rules.board, sai_side)
	var gpt_inv := _inventory(rules.board, gpt_side)
	var sai_total: int = int(sai_inv["total"])
	var gpt_total: int = int(gpt_inv["total"])
	var lead: int = sai_total - gpt_total

	print("----")
	print(
		"GAME%d seed=%d a_is_red=%s red=%s black=%s plies=%d winner=%s reason=%s lost_by_chase=%s chase_warn=%d chase_loser=%s flips=%d caps=%d quiets=%d red_left=%d black_left=%d dark=%d"
		% [game_n, seed_g, str(a_is_red), red_id, black_id, rules.plies_played, winner, end_reason,
			str(rules.lost_by_chase), chase_warn, offender_label, flips, caps, quiets, red_left, black_left, dark_left]
	)
	print(
		"GAME%d Sai(%s) total=%d dark=%d revealed=%s cells=%s"
		% [game_n, "紅" if sai_side == MangqiPiece.ColorSide.RED else "黑", sai_total, sai_inv["dark"], str(sai_inv["revealed"]), str(sai_inv["cells"])]
	)
	print(
		"GAME%d GPT(%s) total=%d dark=%d revealed=%s cells=%s"
		% [game_n, "紅" if gpt_side == MangqiPiece.ColorSide.RED else "黑", gpt_total, gpt_inv["dark"], str(gpt_inv["revealed"]), str(gpt_inv["cells"])]
	)
	print("GAME%d lead Sai−GPT = %d  type_counts Sai=%s GPT=%s" % [game_n, lead, str(sai_inv["by_type"]), str(gpt_inv["by_type"])])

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
	var by_type := {}  # includes dark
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
	# stable order string for by_type
	var ordered := {}
	for nm2 in order:
		if by_type.has(nm2):
			ordered[nm2] = by_type[nm2]
	return {"total": total, "dark": dark, "revealed": revealed, "by_type": ordered, "cells": cells}
