## Shared honest-ignorance helpers for 冚棋 high (Grok) and mid (Gemini) engines.
## Never read piece.type while the piece is still dark. Low/MID keeps the old path.
class_name MangqiKamAiSupport
extends RefCounted

const START_BAG := {
	MangqiKamPiece.Type.CHARIOT: 2,
	MangqiKamPiece.Type.HORSE: 2,
	MangqiKamPiece.Type.CANNON: 2,
	MangqiKamPiece.Type.ADVISOR: 2,
	MangqiKamPiece.Type.ELEPHANT: 2,
	MangqiKamPiece.Type.SOLDIER: 5,
}

const MATE_SCORE := 90000
const GENERAL_CAPTURE := 80000

class UndoRec:
	var piece: MangqiKamPiece
	var victim: MangqiKamPiece
	var from_x: int
	var from_y: int
	var to_x: int
	var to_y: int
	var was_revealed: bool
	var saved_type: int
	var type_overwritten: bool
	var side: int
	var outcome: int
	var last_message: String


static func other_side(side: int) -> int:
	if side == MangqiKamPiece.ColorSide.RED:
		return MangqiKamPiece.ColorSide.BLACK
	return MangqiKamPiece.ColorSide.RED


static func type_from_label(label: String) -> int:
	match label:
		"車":
			return MangqiKamPiece.Type.CHARIOT
		"馬":
			return MangqiKamPiece.Type.HORSE
		"炮":
			return MangqiKamPiece.Type.CANNON
		"仕", "士":
			return MangqiKamPiece.Type.ADVISOR
		"相", "象":
			return MangqiKamPiece.Type.ELEPHANT
		"兵", "卒":
			return MangqiKamPiece.Type.SOLDIER
		"帥", "將":
			return MangqiKamPiece.Type.GENERAL
		_:
			return -1


## Remaining unknown dark-bag types from viewer knowledge. Never peeks dark piece.type.
static func remaining_bag(rules: MangqiKamRules, side: int, viewer: int) -> Array:
	var counts: Dictionary = START_BAG.duplicate()
	if rules == null or rules.board == null:
		return _expand_counts(counts)
	for x in MangqiKamBoard.W:
		for y in MangqiKamBoard.H:
			var p: MangqiKamPiece = rules.board.get_piece(x, y)
			if p == null or p.color != side or not p.is_revealed:
				continue
			if p.type == MangqiKamPiece.Type.GENERAL:
				continue
			if counts.has(p.type):
				counts[p.type] = maxi(0, int(counts[p.type]) - 1)
	if side == viewer:
		for lab in rules.private_losses_for(side):
			var t: int = type_from_label(str(lab))
			if t >= 0 and t != MangqiKamPiece.Type.GENERAL and counts.has(t):
				counts[t] = maxi(0, int(counts[t]) - 1)
	else:
		for rec in rules.public_captures:
			if typeof(rec) != TYPE_DICTIONARY:
				continue
			if bool(rec.get("blind", false)):
				continue
			if int(rec.get("side", -1)) == side:
				continue
			# capturer is the other side: this is a revealed capture of `side`.
			if int(rec.get("side", -1)) != other_side(side):
				continue
			var t2: int = type_from_label(str(rec.get("label", "")))
			if t2 >= 0 and t2 != MangqiKamPiece.Type.GENERAL and counts.has(t2):
				counts[t2] = maxi(0, int(counts[t2]) - 1)
	return _expand_counts(counts)


static func _expand_counts(counts: Dictionary) -> Array:
	var bag: Array = []
	for t in counts.keys():
		for _i in int(counts[t]):
			bag.append(t)
	return bag


static func bag_expected_value(rules: MangqiKamRules, side: int, viewer: int) -> int:
	var bag: Array = remaining_bag(rules, side, viewer)
	if bag.is_empty():
		return MangqiKamPiece.type_value(MangqiKamPiece.Type.SOLDIER)
	var s := 0
	for t in bag:
		s += MangqiKamPiece.type_value(t as MangqiKamPiece.Type)
	return int(s / bag.size())


static func bag_modal_type(rules: MangqiKamRules, side: int, viewer: int) -> int:
	var bag: Array = remaining_bag(rules, side, viewer)
	if bag.is_empty():
		return MangqiKamPiece.Type.SOLDIER
	var counts: Dictionary = {}
	for t in bag:
		counts[t] = int(counts.get(t, 0)) + 1
	var best_t: int = int(bag[0])
	var best_n := -1
	# Stable preference if tied: soldier, advisor, elephant, horse, cannon, chariot (conservative).
	var pref: Array = [
		MangqiKamPiece.Type.SOLDIER,
		MangqiKamPiece.Type.ADVISOR,
		MangqiKamPiece.Type.ELEPHANT,
		MangqiKamPiece.Type.HORSE,
		MangqiKamPiece.Type.CANNON,
		MangqiKamPiece.Type.CHARIOT,
	]
	for t in pref:
		var n: int = int(counts.get(t, 0))
		if n > best_n:
			best_n = n
			best_t = int(t)
	return best_t


## Material value visible to the viewer. Dark → bag expected value, never true type.
static func honest_piece_value(rules: MangqiKamRules, piece: MangqiKamPiece, viewer: int) -> int:
	if piece == null:
		return 0
	if piece.is_revealed:
		return MangqiKamPiece.type_value(piece.type)
	return bag_expected_value(rules, piece.color, viewer)


static func assumed_value_at(x: int, y: int, side: int) -> int:
	var et: int = MangqiKamBoard.assumed_type_at(x, y, side as MangqiKamPiece.ColorSide)
	if et < 0:
		return 0
	return MangqiKamPiece.type_value(et as MangqiKamPiece.Type)


static func capture_gain_honest(rules: MangqiKamRules, victim: MangqiKamPiece, at_x: int, at_y: int, viewer: int) -> int:
	if victim == null:
		return 0
	if victim.is_revealed:
		var v: int = MangqiKamPiece.type_value(victim.type)
		if victim.type == MangqiKamPiece.Type.GENERAL:
			return GENERAL_CAPTURE
		return v
	# Dark victim: bag expectation, plus assumed-role (remove that attack line).
	var ev: int = bag_expected_value(rules, victim.color, viewer)
	var assumed: int = assumed_value_at(at_x, at_y, victim.color)
	# Prefer dismantling a strong assumed attacker (chariot/cannon).
	return ev + assumed / 3


static func filter_sacrifice(rules: MangqiKamRules, moves: Array, viewer: int) -> Array:
	if moves == null or moves.is_empty():
		return moves
	var kept: Array = []
	for m in moves:
		if not is_sacrifice_move(rules, m as MangqiKamMove, viewer):
			kept.append(m)
	if kept.is_empty():
		return moves
	return kept


static func is_sacrifice_move(rules: MangqiKamRules, mv: MangqiKamMove, viewer: int) -> bool:
	if rules == null or mv == null:
		return false
	var piece: MangqiKamPiece = rules.board.get_piece(mv.from_x, mv.from_y)
	var victim: MangqiKamPiece = rules.board.get_piece(mv.to_x, mv.to_y)
	if piece == null:
		return false
	if victim != null and victim.is_revealed and victim.type == MangqiKamPiece.Type.GENERAL:
		return false
	var gain: int = capture_gain_honest(rules, victim, mv.to_x, mv.to_y, viewer)
	if victim != null and victim.is_revealed and victim.type == MangqiKamPiece.Type.GENERAL:
		gain = GENERAL_CAPTURE
	var is_cap: bool = victim != null
	var hung: bool = landed_immediately_capturable(rules, mv, piece, victim, viewer)
	var mover_v: int = honest_piece_value(rules, piece, viewer)
	var net: int = (gain - mover_v) if hung else gain
	if is_cap:
		return net < 0
	return hung and net <= 0


static func landed_immediately_capturable(rules: MangqiKamRules, mv: MangqiKamMove, piece: MangqiKamPiece, victim: MangqiKamPiece, viewer: int = -1) -> bool:
	var side: int = rules.side_to_move
	if viewer < 0:
		viewer = side
	rules.board.remove_piece(mv.from_x, mv.from_y)
	if victim != null:
		rules.board.remove_piece(mv.to_x, mv.to_y)
	rules.board.set_piece(mv.to_x, mv.to_y, piece)
	var was := piece.is_revealed
	var saved_type: int = piece.type
	var overwritten := false
	if not was:
		# Occupancy matters for hung-ness; do not reveal the true hidden type.
		piece.type = bag_modal_type(rules, piece.color, viewer) as MangqiKamPiece.Type
		overwritten = true
	piece.is_revealed = true
	var opp: int = other_side(side)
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
	if overwritten:
		piece.type = saved_type as MangqiKamPiece.Type
	rules.board.remove_piece(mv.to_x, mv.to_y)
	rules.board.set_piece(mv.from_x, mv.from_y, piece)
	if victim != null:
		rules.board.set_piece(mv.to_x, mv.to_y, victim)
	return hung


## Apply a search move honestly: a newly revealed dark piece gets a bag-modal stand-in type, never its hidden type.
static func apply_honest(rules: MangqiKamRules, mv: MangqiKamMove, viewer: int) -> UndoRec:
	var u := UndoRec.new()
	u.from_x = mv.from_x
	u.from_y = mv.from_y
	u.to_x = mv.to_x
	u.to_y = mv.to_y
	u.side = rules.side_to_move
	u.outcome = rules.outcome
	u.last_message = rules.last_message
	u.piece = rules.board.get_piece(mv.from_x, mv.from_y)
	u.victim = rules.board.get_piece(mv.to_x, mv.to_y)
	u.was_revealed = u.piece.is_revealed if u.piece != null else true
	u.saved_type = 0
	u.type_overwritten = false
	if u.piece == null:
		return u
	rules.board.remove_piece(mv.from_x, mv.from_y)
	if u.victim != null:
		u.victim.is_on_board = false
		rules.board.remove_piece(mv.to_x, mv.to_y)
	rules.board.set_piece(mv.to_x, mv.to_y, u.piece)
	if not u.was_revealed:
		u.saved_type = u.piece.type
		u.type_overwritten = true
		u.piece.type = bag_modal_type(rules, u.piece.color, viewer) as MangqiKamPiece.Type
		u.piece.is_revealed = true
	rules.side_to_move = other_side(u.side)
	return u


static func undo_honest(rules: MangqiKamRules, u: UndoRec) -> void:
	if u == null or u.piece == null:
		return
	rules.board.remove_piece(u.to_x, u.to_y)
	if u.type_overwritten:
		u.piece.type = u.saved_type as MangqiKamPiece.Type
	u.piece.is_revealed = u.was_revealed
	rules.board.set_piece(u.from_x, u.from_y, u.piece)
	if u.victim != null:
		u.victim.is_on_board = true
		rules.board.set_piece(u.to_x, u.to_y, u.victim)
	rules.side_to_move = u.side
	rules.outcome = u.outcome
	rules.last_message = u.last_message


static func is_immediate_win(rules: MangqiKamRules, mv: MangqiKamMove, viewer: int) -> bool:
	var victim: MangqiKamPiece = rules.board.get_piece(mv.to_x, mv.to_y)
	if victim != null and victim.is_revealed and victim.type == MangqiKamPiece.Type.GENERAL:
		return true
	var u: UndoRec = apply_honest(rules, mv, viewer)
	var opp: int = rules.side_to_move
	var in_check := rules.is_in_check(opp)
	var opp_moves: Array = rules.get_legal_moves(opp)
	var win := opp_moves.is_empty()  # 將死 or 困斃（規格兩者皆勝）
	undo_honest(rules, u)
	return win


static func is_certain_mate_mid(rules: MangqiKamRules, mv: MangqiKamMove, viewer: int) -> bool:
	# Mid: certain 1-ply win. Revealed movers use their true type.
	# Dark movers: never assume post-reveal attacks (Gemini §二.1). Only occupancy +
	# unmoved pieces' assumed / revealed fire, or a direct assumed-identity capture of the general.
	var victim: MangqiKamPiece = rules.board.get_piece(mv.to_x, mv.to_y)
	if victim != null and victim.is_revealed and victim.type == MangqiKamPiece.Type.GENERAL:
		return true
	var mover: MangqiKamPiece = rules.board.get_piece(mv.from_x, mv.from_y)
	if mover == null:
		return false
	# Dark piece capturing the general by assumed identity.
	if victim != null and victim.is_revealed and victim.type == MangqiKamPiece.Type.GENERAL:
		return true
	if not mover.is_revealed:
		# Occupy-only apply: stand-in type is soldier (weak attacks), never hidden true type.
		var u: UndoRec = apply_occupy_only(rules, mv)
		var win := rules.get_legal_moves(rules.side_to_move).is_empty()
		undo_honest(rules, u)
		return win
	var u2: UndoRec = apply_honest(rules, mv, viewer)
	var win2 := rules.get_legal_moves(rules.side_to_move).is_empty()
	undo_honest(rules, u2)
	return win2


static func apply_occupy_only(rules: MangqiKamRules, mv: MangqiKamMove) -> UndoRec:
	var u := UndoRec.new()
	u.from_x = mv.from_x
	u.from_y = mv.from_y
	u.to_x = mv.to_x
	u.to_y = mv.to_y
	u.side = rules.side_to_move
	u.outcome = rules.outcome
	u.last_message = rules.last_message
	u.piece = rules.board.get_piece(mv.from_x, mv.from_y)
	u.victim = rules.board.get_piece(mv.to_x, mv.to_y)
	u.was_revealed = u.piece.is_revealed if u.piece != null else true
	u.saved_type = 0
	u.type_overwritten = false
	if u.piece == null:
		return u
	rules.board.remove_piece(mv.from_x, mv.from_y)
	if u.victim != null:
		u.victim.is_on_board = false
		rules.board.remove_piece(mv.to_x, mv.to_y)
	rules.board.set_piece(mv.to_x, mv.to_y, u.piece)
	if not u.was_revealed:
		u.saved_type = u.piece.type
		u.type_overwritten = true
		# Conservative occupant: soldier. Not the hidden type. Attacks are not relied on for certain mate.
		u.piece.type = MangqiKamPiece.Type.SOLDIER
		u.piece.is_revealed = true
	rules.side_to_move = other_side(u.side)
	return u


static func gives_check(rules: MangqiKamRules, mv: MangqiKamMove, viewer: int) -> bool:
	var u: UndoRec = apply_honest(rules, mv, viewer)
	var chk := rules.is_in_check(rules.side_to_move)
	undo_honest(rules, u)
	return chk


static func would_reach_perpetual_limit(rules: MangqiKamRules, mv: MangqiKamMove, viewer: int) -> bool:
	# Brief: do not play a move that would reach the 6th consecutive long-check / long-chase, unless it wins.
	if is_immediate_win(rules, mv, viewer):
		return false
	var side: int = rules.side_to_move
	var checks_now: int = rules.consecutive_checks if rules.last_check_side == side else 0
	if gives_check(rules, mv, viewer) and checks_now + 1 >= MangqiKamRules.CHECK_LIMIT:
		return true
	if rules.chase_side == side and rules.chase_count + 1 >= MangqiKamRules.CHASE_LIMIT:
		var victim: MangqiKamPiece = rules.board.get_piece(mv.to_x, mv.to_y)
		# After the move, if the previous chase target is still threatened, count continues.
		var u: UndoRec = apply_honest(rules, mv, viewer)
		var still := false
		if rules.chase_piece_id >= 0:
			for x in MangqiKamBoard.W:
				for y in MangqiKamBoard.H:
					var p: MangqiKamPiece = rules.board.get_piece(x, y)
					if p != null and p.id == rules.chase_piece_id:
						if rules._square_attacked_by(x, y, side):
							still = true
						break
		undo_honest(rules, u)
		if still:
			return true
		# Direct capture of a chased piece resets; already handled if not still.
		if victim != null and victim.id == rules.chase_piece_id:
			return false
	return false


static func filter_perpetual(rules: MangqiKamRules, moves: Array, viewer: int) -> Array:
	if moves == null or moves.is_empty():
		return moves
	# Cheap path: counters far from the limit — no need to simulate every move.
	var checks_now: int = rules.consecutive_checks if rules.last_check_side == rules.side_to_move else 0
	if checks_now < 5 and rules.chase_count < 5:
		return moves
	var kept: Array = []
	for m in moves:
		if not would_reach_perpetual_limit(rules, m as MangqiKamMove, viewer):
			kept.append(m)
	if kept.is_empty():
		return moves
	return kept


static func count_dark(rules: MangqiKamRules) -> int:
	var n := 0
	if rules == null or rules.board == null:
		return 0
	for x in MangqiKamBoard.W:
		for y in MangqiKamBoard.H:
			var p: MangqiKamPiece = rules.board.get_piece(x, y)
			if p != null and not p.is_revealed:
				n += 1
	return n


static func evaluate_material_crossing(rules: MangqiKamRules, stm: int, viewer: int, cross_adv: int, cross_ele: int) -> int:
	var sc := 0
	for x in MangqiKamBoard.W:
		for y in MangqiKamBoard.H:
			var p: MangqiKamPiece = rules.board.get_piece(x, y)
			if p == null:
				continue
			var v: int = honest_piece_value(rules, p, viewer)
			if p.is_revealed:
				if p.type == MangqiKamPiece.Type.ADVISOR and MangqiKamBoard.crossed_river(y, p.color):
					v += cross_adv
				elif p.type == MangqiKamPiece.Type.ELEPHANT and MangqiKamBoard.crossed_river(y, p.color):
					v += cross_ele
			if p.color == stm:
				sc += v
			else:
				sc -= v
	return sc


static func assumed_of_mover(rules: MangqiKamRules, mv: MangqiKamMove) -> int:
	var p: MangqiKamPiece = rules.board.get_piece(mv.from_x, mv.from_y)
	if p == null:
		return -1
	if p.is_revealed:
		return p.type
	return rules.board.effective_type(p, mv.from_x, mv.from_y)


static func is_central_soldier_square(x: int, y: int, side: int) -> bool:
	if x != 4:
		return false
	if side == MangqiKamPiece.ColorSide.RED:
		return y == 6
	return y == 3


static func same_move(a: MangqiKamMove, b: MangqiKamMove) -> bool:
	if a == null or b == null:
		return false
	return a.from_x == b.from_x and a.from_y == b.from_y and a.to_x == b.to_x and a.to_y == b.to_y
