## 冚棋 AI — 學校高＝Grok 研究引擎（HARD）；中＝Gemini 研究引擎（GEMINI）；低＝既有 MID（吃子／將軍評分，不改）。
## EASY／GPT 仍隨機。舊對局設定文案 GPT／Grok／Sai 不變；HARD 接新高，MID 維持舊中檔。高／中不偷看未揭真身。
class_name MangqiKamAi
extends RefCounted

var level: int = 0  # MangqiKamSession.AiLevel
var rng := RandomNumberGenerator.new()
var _high := MangqiKamAiHigh.new()
var _gemini := MangqiKamAiGemini.new()

func _init() -> void:
	rng.randomize()

func choose_move(rules: MangqiKamRules) -> MangqiKamMove:
	if level == int(MangqiKamSession.AiLevel.GEMINI):
		return _gemini.choose_move(rules, rng)
	if level == int(MangqiKamSession.AiLevel.HARD) or level == int(MangqiKamSession.AiLevel.HIDDEN):
		return _high.choose_move(rules, rng)
	var moves: Array = rules.get_legal_moves()
	if moves.is_empty():
		return null
	# 2026-11-22 禁送子硬閘（冚棋）：有非送子著就丟掉送子著。
	moves = _filter_sacrifice_moves(rules, moves)
	if moves.is_empty():
		return null
	if level <= 0:
		return moves[rng.randi_range(0, moves.size() - 1)]
	var best: Array = []
	var best_score := -999999
	for m in moves:
		var mv: MangqiKamMove = m
		var sc := _score(rules, mv)
		if sc > best_score:
			best_score = sc
			best = [mv]
		elif sc == best_score:
			best.append(mv)
	if level >= 2 and best_score < 500:
		# Hard: try 1-ply opponent reply penalty on top candidates
		var refined: Array = []
		var best2 := -999999
		var pool: Array = best if best.size() <= 12 else best.slice(0, 12)
		# Also include a few other high-ish moves
		var scored: Array = []
		for m2 in moves:
			scored.append({"m": m2, "s": _score(rules, m2 as MangqiKamMove)})
		scored.sort_custom(func(a, b): return a["s"] > b["s"])
		pool = []
		for i in mini(10, scored.size()):
			pool.append(scored[i]["m"])
		for m3 in pool:
			var sc2 := _score(rules, m3 as MangqiKamMove) - _opp_reply_threat(rules, m3 as MangqiKamMove)
			if sc2 > best2:
				best2 = sc2
				refined = [m3]
			elif sc2 == best2:
				refined.append(m3)
		if not refined.is_empty():
			best = refined
	return best[rng.randi_range(0, best.size() - 1)]

func _score(rules: MangqiKamRules, mv: MangqiKamMove) -> int:
	var victim: MangqiKamPiece = rules.board.get_piece(mv.to_x, mv.to_y)
	var sc := rng.randi_range(0, 3)
	if victim != null:
		# Honest: if dark, use assumed type value (visible identity)
		var et: int = rules.board.effective_type(victim, mv.to_x, mv.to_y)
		if victim.is_revealed:
			sc += MangqiKamPiece.type_value(victim.type)
		else:
			sc += MangqiKamPiece.type_value(et as MangqiKamPiece.Type) / 2
		if victim.type == MangqiKamPiece.Type.GENERAL:
			sc += 50000
	# Prefer revealing with a capture / central advance lightly
	var mover: MangqiKamPiece = rules.board.get_piece(mv.from_x, mv.from_y)
	if mover != null and not mover.is_revealed and victim != null:
		sc += 30
	# Check bonus via fork apply
	sc += _gives_check_bonus(rules, mv)
	return sc

func _gives_check_bonus(rules: MangqiKamRules, mv: MangqiKamMove) -> int:
	var side: int = rules.side_to_move
	var piece: MangqiKamPiece = rules.board.get_piece(mv.from_x, mv.from_y)
	var victim: MangqiKamPiece = rules.board.get_piece(mv.to_x, mv.to_y)
	rules.board.remove_piece(mv.from_x, mv.from_y)
	if victim != null:
		rules.board.remove_piece(mv.to_x, mv.to_y)
	rules.board.set_piece(mv.to_x, mv.to_y, piece)
	var was := piece.is_revealed
	piece.is_revealed = true
	var opp: int = MangqiKamPiece.ColorSide.BLACK if side == MangqiKamPiece.ColorSide.RED else MangqiKamPiece.ColorSide.RED
	var chk := rules.is_in_check(opp)
	piece.is_revealed = was
	rules.board.remove_piece(mv.to_x, mv.to_y)
	rules.board.set_piece(mv.from_x, mv.from_y, piece)
	if victim != null:
		rules.board.set_piece(mv.to_x, mv.to_y, victim)
	return 120 if chk else 0

func _opp_reply_threat(rules: MangqiKamRules, mv: MangqiKamMove) -> int:
	## Approximate: after move, does opponent have a capture of our high piece?
	var side: int = rules.side_to_move
	var piece: MangqiKamPiece = rules.board.get_piece(mv.from_x, mv.from_y)
	var victim: MangqiKamPiece = rules.board.get_piece(mv.to_x, mv.to_y)
	rules.board.remove_piece(mv.from_x, mv.from_y)
	if victim != null:
		rules.board.remove_piece(mv.to_x, mv.to_y)
	rules.board.set_piece(mv.to_x, mv.to_y, piece)
	var was := piece.is_revealed
	piece.is_revealed = true
	var opp: int = MangqiKamPiece.ColorSide.BLACK if side == MangqiKamPiece.ColorSide.RED else MangqiKamPiece.ColorSide.RED
	var threat := 0
	for m in rules._pseudo_legal_moves(opp):
		var om: MangqiKamMove = m
		var v2: MangqiKamPiece = rules.board.get_piece(om.to_x, om.to_y)
		if v2 != null and v2.color == side:
			var et2: int = rules.board.effective_type(v2, om.to_x, om.to_y)
			threat = maxi(threat, MangqiKamPiece.type_value(et2 as MangqiKamPiece.Type) / 3)
	piece.is_revealed = was
	rules.board.remove_piece(mv.to_x, mv.to_y)
	rules.board.set_piece(mv.from_x, mv.from_y, piece)
	if victim != null:
		rules.board.set_piece(mv.to_x, mv.to_y, victim)
	return threat

func _filter_sacrifice_moves(rules: MangqiKamRules, moves: Array) -> Array:
	if moves == null or moves.is_empty():
		return moves
	var kept: Array = []
	for m in moves:
		if not _is_sacrifice_move(rules, m as MangqiKamMove):
			kept.append(m)
	if kept.is_empty():
		return moves
	return kept

func _is_sacrifice_move(rules: MangqiKamRules, mv: MangqiKamMove) -> bool:
	if rules == null or mv == null:
		return false
	var piece: MangqiKamPiece = rules.board.get_piece(mv.from_x, mv.from_y)
	var victim: MangqiKamPiece = rules.board.get_piece(mv.to_x, mv.to_y)
	if piece == null:
		return false
	# 吃將／帥不是送子。
	if victim != null and victim.is_revealed and victim.type == MangqiKamPiece.Type.GENERAL:
		return false
	var gain: int = 0
	var is_cap: bool = victim != null
	if is_cap:
		if victim.is_revealed:
			gain = MangqiKamPiece.type_value(victim.type)
		else:
			var et: int = rules.board.effective_type(victim, mv.to_x, mv.to_y)
			gain = MangqiKamPiece.type_value(et as MangqiKamPiece.Type)
	var hung: bool = _landed_immediately_capturable(rules, mv, piece, victim)
	var mover_v: int = MangqiKamPiece.type_value(piece.type)
	var net: int = (gain - mover_v) if hung else gain
	if is_cap:
		return net < 0
	return hung and net <= 0

func _landed_immediately_capturable(rules: MangqiKamRules, mv: MangqiKamMove, piece: MangqiKamPiece, victim: MangqiKamPiece) -> bool:
	var side: int = rules.side_to_move
	rules.board.remove_piece(mv.from_x, mv.from_y)
	if victim != null:
		rules.board.remove_piece(mv.to_x, mv.to_y)
	rules.board.set_piece(mv.to_x, mv.to_y, piece)
	var was := piece.is_revealed
	piece.is_revealed = true
	var opp: int = MangqiKamPiece.ColorSide.BLACK if side == MangqiKamPiece.ColorSide.RED else MangqiKamPiece.ColorSide.RED
	var hung := false
	for om0 in rules.get_legal_moves(opp):
		var om: MangqiKamMove = om0
		if om == null:
			continue
		if int(om.to_x) == int(mv.to_x) and int(om.to_y) == int(mv.to_y):
			var t: MangqiKamPiece = rules.board.get_piece(om.to_x, om.to_y)
			if t != null and t.color == side:
				hung = true
				break
	piece.is_revealed = was
	rules.board.remove_piece(mv.to_x, mv.to_y)
	rules.board.set_piece(mv.from_x, mv.from_y, piece)
	if victim != null:
		rules.board.set_piece(mv.to_x, mv.to_y, victim)
	return hung
