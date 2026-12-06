## 冚棋中難度（學校「中」）：Gemini Neon 研究編成的淺層引擎。
## 與高（Grok 搜索）不同構：根節點將死／困斃 1 步預檢 + 1 層著法評分，無 2–3 層搜索。
class_name MangqiKamAiGemini
extends RefCounted

const MATE := 90000

func choose_move(rules: MangqiKamRules, rng: RandomNumberGenerator) -> MangqiKamMove:
	if rules == null:
		return null
	var viewer: int = rules.side_to_move
	var moves: Array = rules.get_legal_moves()
	if moves.is_empty():
		return null
	moves = MangqiKamAiSupport.filter_sacrifice(rules, moves, viewer)
	if moves.is_empty():
		return null
	moves = MangqiKamAiSupport.filter_perpetual(rules, moves, viewer)
	var mates: Array = []
	var checks: Dictionary = {}  # instance id → bool, filled while probing mates
	var S := MangqiKamAiSupport
	for m0 in moves:
		var m: MangqiKamMove = m0
		var mover: MangqiKamPiece = rules.board.get_piece(m.from_x, m.from_y)
		var victim: MangqiKamPiece = rules.board.get_piece(m.to_x, m.to_y)
		if victim != null and victim.is_revealed and victim.type == MangqiKamPiece.Type.GENERAL:
			mates.append(m)
			continue
		var u
		if mover != null and not mover.is_revealed:
			u = S.apply_occupy_only(rules, m)
		else:
			u = S.apply_honest(rules, m, viewer)
		var opp_empty: bool = rules.get_legal_moves(rules.side_to_move).is_empty()
		var in_chk: bool = rules.is_in_check(rules.side_to_move)
		S.undo_honest(rules, u)
		if opp_empty:
			mates.append(m)
		checks[m] = in_chk
	if not mates.is_empty():
		return mates[rng.randi_range(0, mates.size() - 1)]
	var best: Array = []
	var best_sc := -999999
	for m0 in moves:
		var mv: MangqiKamMove = m0
		var sc: int = _score_move(rules, mv, viewer, bool(checks.get(mv, false)))
		if sc > best_sc:
			best_sc = sc
			best = [mv]
		elif sc == best_sc:
			best.append(mv)
	if best.is_empty():
		return moves[rng.randi_range(0, moves.size() - 1)]
	return best[rng.randi_range(0, best.size() - 1)]


func _score_move(rules: MangqiKamRules, mv: MangqiKamMove, viewer: int, already_check: bool) -> int:
	var S := MangqiKamAiSupport
	var mover: MangqiKamPiece = rules.board.get_piece(mv.from_x, mv.from_y)
	var victim: MangqiKamPiece = rules.board.get_piece(mv.to_x, mv.to_y)
	if mover == null:
		return -1000
	var sc := 0
	# Tiny noise only for ties among quiet moves; not a search term.
	sc += 0
	if victim != null:
		if victim.is_revealed:
			sc += MangqiKamPiece.type_value(victim.type)
			if victim.type == MangqiKamPiece.Type.GENERAL:
				return MATE
		else:
			# Mid uses assumed-role value (visible identity), not high's bag-EV mix.
			var assumed: int = S.assumed_value_at(mv.to_x, mv.to_y, victim.color)
			sc += assumed
			# 打宮：盲吃敵方九宮暗仕／暗相
			var at: int = MangqiKamBoard.assumed_type_at(mv.to_x, mv.to_y, victim.color)
			if MangqiKamBoard.in_palace(mv.to_x, mv.to_y, victim.color) and at in [
				MangqiKamPiece.Type.ADVISOR, MangqiKamPiece.Type.ELEPHANT
			]:
				sc += 55
	var mover_dark: bool = not mover.is_revealed
	var et: int = S.assumed_of_mover(rules, mv)
	var revealed_count: int = _revealed_non_general(rules)
	var opening: bool = revealed_count < 10
	var midgame: bool = revealed_count >= 10 and revealed_count <= 22

	# Flip bonus for low-mobility dark squares (兵／仕／相). Shrinks if our bag EV already dropped.
	var bag_ev: int = S.bag_expected_value(rules, mover.color, viewer)
	var flip_scale: int = 1 if bag_ev >= 280 else 0  # after majors appear, stop chasing flips
	if mover_dark and flip_scale > 0:
		if et == MangqiKamPiece.Type.SOLDIER:
			# 三、七、五路暗兵最高優先（x=2,6,4）；邊兵較次。
			if mv.from_x in [2, 4, 6]:
				sc += 36
			else:
				sc += 16
		elif et == MangqiKamPiece.Type.CANNON:
			# 暗炮：有吃（尤其暗馬／無根）才高；空翻扣分。
			if victim != null:
				sc += 32
			else:
				sc -= 14
		elif et == MangqiKamPiece.Type.ADVISOR or et == MangqiKamPiece.Type.ELEPHANT:
			sc += 10  # 中優先：鞏固或開獎，但勿一次搬空
		elif et == MangqiKamPiece.Type.HORSE:
			# 暗馬中低優先：兵未推開時較少加分。
			if _file_soldier_cleared(rules, mover.color, mv.from_x):
				sc += 14
			else:
				sc += 4
		elif et == MangqiKamPiece.Type.CHARIOT:
			if victim == null:
				sc -= 42
			# 有吃才考慮亮車：分數已含吃子分

	# 宮防：不要同時搬空雙暗仕／最後一枚暗仕或暗相。
	if mover_dark and (et == MangqiKamPiece.Type.ADVISOR or et == MangqiKamPiece.Type.ELEPHANT):
		if _dark_palace_guards(rules, mover.color) <= 1:
			sc -= 30

	# 過河明仕／相：小加分（淺於高的主動殺網權重）。
	if not mover_dark:
		if mover.type == MangqiKamPiece.Type.ADVISOR and MangqiKamBoard.crossed_river(mv.to_y, mover.color):
			sc += 14
			if MangqiKamBoard.in_palace(mv.to_x, mv.to_y, S.other_side(mover.color)):
				sc += 10  # 貼身鎖喉
		elif mover.type == MangqiKamPiece.Type.ELEPHANT and MangqiKamBoard.crossed_river(mv.to_y, mover.color):
			sc += 12

	# Check bonus (less than old mid's +120; mate already handled).
	if already_check:
		sc += 70
		if not mover_dark and mover.type == MangqiKamPiece.Type.CANNON:
			sc += 8
		elif not mover_dark and mover.type == MangqiKamPiece.Type.HORSE:
			sc += 6

	# 40 步和：佔優提高吃子，劣勢少吃。
	if rules.no_capture_plies >= 24:
		var mat: int = S.evaluate_material_crossing(rules, viewer, viewer, 8, 8)
		if victim != null:
			if mat > 200:
				sc += 25
			elif mat < -200:
				sc -= 25
	elif rules.no_capture_plies >= 20:
		var mat2: int = S.evaluate_material_crossing(rules, viewer, viewer, 8, 8)
		if victim != null and mat2 < -200:
			sc -= 18

	# Midgame: slight preference to press assumed palace defenders with revealed pieces.
	if midgame and victim != null and not victim.is_revealed and MangqiKamBoard.in_palace(mv.to_x, mv.to_y, victim.color):
		sc += 12

	if opening and not mover_dark and mover.type == MangqiKamPiece.Type.CHARIOT and victim == null:
		sc -= 8

	return sc


func _revealed_non_general(rules: MangqiKamRules) -> int:
	var n := 0
	for x in MangqiKamBoard.W:
		for y in MangqiKamBoard.H:
			var p: MangqiKamPiece = rules.board.get_piece(x, y)
			if p != null and p.is_revealed and p.type != MangqiKamPiece.Type.GENERAL:
				n += 1
	return n


func _dark_palace_guards(rules: MangqiKamRules, side: int) -> int:
	var n := 0
	for x in MangqiKamBoard.W:
		for y in MangqiKamBoard.H:
			var p: MangqiKamPiece = rules.board.get_piece(x, y)
			if p == null or p.color != side or p.is_revealed:
				continue
			var at: int = rules.board.effective_type(p, x, y)
			if at == MangqiKamPiece.Type.ADVISOR or at == MangqiKamPiece.Type.ELEPHANT:
				n += 1
	return n


func _file_soldier_cleared(rules: MangqiKamRules, side: int, horse_x: int) -> bool:
	# 三／七路兵位 roughly in front of horses at x=1 / 7 → look at x=2 / 6.
	var sx: int = 2 if horse_x <= 2 else (6 if horse_x >= 6 else 4)
	var sy: int = 6 if side == MangqiKamPiece.ColorSide.RED else 3
	var p: MangqiKamPiece = rules.board.get_piece(sx, sy)
	return p == null or p.color != side or p.is_revealed
