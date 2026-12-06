## Four-player (split-board) match session. Independent from MangqiMatchSession.
## Skills, draw offer, chase and Elo are wired here; classic session is untouched.
## One match settles Elo once (not once per half).
class_name MangqiFourMatchSession
extends RefCounted

enum Mode { PVAI, PVP }
enum AiLevel { EASY, MID, HARD, HIDDEN, SAI, GEMINI, DOUBAO }

const HIDDEN_UNLOCK_RATING := 1500

var rules: MangqiFourMatchRules
var mode: Mode = Mode.PVAI
var ai_level: AiLevel = AiLevel.MID
var has_started: bool = false
var human_display_name: String = "你"
var opponent_display_name: String = "對手"
var player_a_username: String = ""
var player_b_username: String = ""
## Per-seat usernames [PL, OL, PR, OR]. Empty = AI (opp) or co-controlled by teammate.
## Seat 0 always the home-logged player A. Seats 1/3 = opponent team; 0/2 = player team.
var seat_usernames: Array = ["", "", "", ""]
## School-flow duo pairings: empty username means AI. Official menu keeps teammate co-control (default false).
var empty_seats_are_ai: bool = false
var seat_ratings: Array = [
	MangqiEloCalculator.STARTING_RATING,
	MangqiEloCalculator.STARTING_RATING,
	MangqiEloCalculator.STARTING_RATING,
	MangqiEloCalculator.STARTING_RATING,
]
var seat_new_ratings: Array = [null, null, null, null]
var seat_deltas: Array = [null, null, null, null]
var _ai: MangqiFourAi = null
var _rng: RandomNumberGenerator

## Cast order: player-left, opp-left, player-right, opp-right. -1 until chosen.
var cast_ids: Array = [-1, -1, -1, -1]
var _rt_player_left: MangqiCornerCastRuntime = null
var _rt_opp_left: MangqiCornerCastRuntime = null
var _rt_player_right: MangqiCornerCastRuntime = null
var _rt_opp_right: MangqiCornerCastRuntime = null

var player_rating: int = MangqiEloCalculator.STARTING_RATING
var opponent_rating: int = MangqiEloCalculator.STARTING_RATING
var _elo_settled: bool = false
var new_rating_player = null
var new_rating_opponent = null
var rating_delta_player = null
var rating_delta_opponent = null

var _pending_draw_offer: bool = false
var _draw_offerer_is_player: bool = true
var last_chase_warned: bool = false
## Per-ply history for 回棋. Each entry is the state BEFORE that ply.
var _ply_log: Array = []

func _init() -> void:
	rules = MangqiFourMatchRules.new()
	_rng = RandomNumberGenerator.new()
	_rng.randomize()

func start_match(level: AiLevel = AiLevel.MID, match_mode: Mode = Mode.PVAI) -> void:
	mode = match_mode
	ai_level = level
	_rng.randomize()
	rules = MangqiFourMatchRules.new()
	rules.before_flip_hook = Callable(self, "_on_before_flip")
	rules.start_new_match(_rng)
	# AI helper whenever any phase is not human-controlled.
	if _any_seat_is_ai():
		_ai = MangqiFourAi.new(_rng, ai_level)
		if _ai.has_method('reset_sai_script'):
			_ai.reset_sai_script()
	else:
		_ai = null
	has_started = true
	_ply_log = []
	_elo_settled = false
	new_rating_player = null
	new_rating_opponent = null
	rating_delta_player = null
	rating_delta_opponent = null
	seat_new_ratings = [null, null, null, null]
	seat_deltas = [null, null, null, null]
	_pending_draw_offer = false
	last_chase_warned = false
	_bind_cast()
	if mode == Mode.PVAI:
		opponent_rating = MangqiEloCalculator.get_ai_virtual_rating(ai_level)

static func difficulty_label(level: AiLevel) -> String:
	match level:
		AiLevel.EASY:
			return "GPT"
		AiLevel.MID:
			return "Grok"
		AiLevel.HARD:
			return "超Sai"
		AiLevel.HIDDEN:
			return "隱藏"
		AiLevel.SAI:
			return "Sai"
		AiLevel.GEMINI:
			return "Gemini"
		AiLevel.DOUBAO:
			return "豆包"
		_:
			return "?"

static func is_hidden_unlocked(_player_rating_value: int) -> bool:
	# Jacky 2026-10-31: Hidden 暫免積分解鎖。
	return true

## Four distinct corners. Rejects duplicates and unknown ids. Does not partial-apply.
func set_four_cast(ids: Array) -> bool:
	if not cast_ids_are_distinct(ids):
		return false
	cast_ids = [int(ids[0]), int(ids[1]), int(ids[2]), int(ids[3])]
	if has_started:
		_bind_cast()
	return true

static func cast_ids_are_distinct(ids: Array) -> bool:
	if ids.size() != 4:
		return false
	var seen := {}
	for raw in ids:
		var id := int(raw)
		if not MangqiCornerCast.is_valid_id(id):
			return false
		if seen.has(id):
			return false
		seen[id] = true
	return true

## PvAI: pick one remaining id. Returns -1 if none left.
func auto_pick_remaining(rng: RandomNumberGenerator = null) -> int:
	var remain: Array = []
	for e in MangqiCornerCast.catalog():
		var id := int(e["id"])
		if id not in cast_ids:
			remain.append(id)
	if remain.is_empty():
		return -1
	var use := rng if rng != null else _rng
	return int(remain[use.randi_range(0, remain.size() - 1)])

func configure_ratings(p_player: int, p_opponent: int = MangqiEloCalculator.STARTING_RATING) -> void:
	player_rating = p_player
	if mode == Mode.PVAI:
		opponent_rating = MangqiEloCalculator.get_ai_virtual_rating(ai_level)
	else:
		opponent_rating = p_opponent

func is_finished() -> bool:
	return has_started and rules.is_finished()

func colors_assigned() -> bool:
	return rules.colors_assigned

func player_color() -> int:
	return rules.player_color

func opponent_color() -> int:
	return rules.opponent_color

func is_human_to_move() -> bool:
	if not has_started or is_finished():
		return false
	if _pending_draw_offer:
		return false
	return _phase_controlled_by_human(rules.phase)

func needs_ai_move() -> bool:
	if not has_started or is_finished():
		return false
	if _pending_draw_offer:
		return false
	if _phase_controlled_by_human(rules.phase):
		return false
	# Need AI runtime whenever any seat is AI-controlled.
	return _ai != null or _any_seat_is_ai()

func _any_seat_is_ai() -> bool:
	for i in 4:
		if not _seat_has_human_controller(i):
			return true
	return false

## Phase index 0..3 maps to seats PL/OL/PR/OR.
func _phase_controlled_by_human(phase: int) -> bool:
	return _seat_has_human_controller(int(phase) % 4)

func _seat_has_human_controller(seat: int) -> bool:
	seat = int(seat) % 4
	# Unconfigured seats → classic mode semantics (PVAI: player halves human; PVP: all human).
	if human_seat_count() == 0:
		if mode == Mode.PVP:
			return true
		return seat == 0 or seat == 2
	var u := str(seat_usernames[seat]).strip_edges() if seat < seat_usernames.size() else ""
	if u != "":
		return true
	if empty_seats_are_ai:
		# Versus only: after a named teammate has crossed on their own phase, they
		# take over this empty AI teammate seat. Coop empty seats are enemy AI
		# (teammate also empty), so this returns false. Official menu (flag false)
		# keeps teammate co-control below.
		return _takeover_controller_for_empty_ai_teammate(seat) != ""
	# Team co-control: empty teammate seat is played by the other human on same team.
	if seat == 0 or seat == 2:
		var other := 2 if seat == 0 else 0
		var ou := str(seat_usernames[other]).strip_edges() if other < seat_usernames.size() else ""
		return ou != ""
	if seat == 1 or seat == 3:
		var other2 := 3 if seat == 1 else 1
		var ou2 := str(seat_usernames[other2]).strip_edges() if other2 < seat_usernames.size() else ""
		return ou2 != ""
	return false

func human_seat_count() -> int:
	var n := 0
	var seen := {}
	for i in 4:
		var u := str(seat_usernames[i]).strip_edges() if i < seat_usernames.size() else ""
		if u == "":
			continue
		var key := u.to_lower()
		if seen.has(key):
			continue
		seen[key] = true
		n += 1
	return n

func configure_seats(usernames: Array, ratings: Array = []) -> void:
	seat_usernames = ["", "", "", ""]
	seat_ratings = [
		MangqiEloCalculator.STARTING_RATING,
		MangqiEloCalculator.STARTING_RATING,
		MangqiEloCalculator.STARTING_RATING,
		MangqiEloCalculator.STARTING_RATING,
	]
	for i in mini(4, usernames.size()):
		seat_usernames[i] = str(usernames[i]).strip_edges()
	for i in mini(4, ratings.size()):
		seat_ratings[i] = int(ratings[i])
	# Sync legacy A/B fields (A=seat0, B=first opp human).
	player_a_username = str(seat_usernames[0])
	player_b_username = ""
	for idx in [1, 3]:
		if str(seat_usernames[idx]) != "":
			player_b_username = str(seat_usernames[idx])
			break
	# Derive mode: any AI-controlled opp phase → keep AI helper; all-human → PVP.
	if _seat_has_human_controller(1) or _seat_has_human_controller(3):
		if not _any_seat_is_ai():
			mode = Mode.PVP
		elif _seat_has_human_controller(1) or _seat_has_human_controller(3):
			mode = Mode.PVP  # mixed: humans on opp; AI may still fill empty seats
	else:
		mode = Mode.PVAI
	# Team rating averages for legacy configure_ratings path.
	player_rating = _team_avg_rating(true)
	opponent_rating = _team_avg_rating(false)

func _team_avg_rating(player_team: bool) -> int:
	var idxs: Array = [0, 2] if player_team else [1, 3]
	var sum := 0
	var n := 0
	for i in idxs:
		var u := str(seat_usernames[i]).strip_edges()
		if u == "":
			continue
		sum += int(seat_ratings[i])
		n += 1
	if n == 0:
		if player_team:
			return MangqiEloCalculator.STARTING_RATING
		return MangqiEloCalculator.get_ai_virtual_rating(ai_level)
	return int(round(float(sum) / float(n)))

func _controller_username_for_seat(seat: int) -> String:
	seat = int(seat) % 4
	var u := str(seat_usernames[seat]).strip_edges() if seat < seat_usernames.size() else ""
	if u != "":
		return u
	if empty_seats_are_ai:
		return _takeover_controller_for_empty_ai_teammate(seat)
	if seat == 0 or seat == 2:
		var other := 2 if seat == 0 else 0
		return str(seat_usernames[other]).strip_edges() if other < seat_usernames.size() else ""
	var other2 := 3 if seat == 1 else 1
	return str(seat_usernames[other2]).strip_edges() if other2 < seat_usernames.size() else ""

func _teammate_seat(seat: int) -> int:
	seat = int(seat) % 4
	if seat == 0:
		return 2
	if seat == 2:
		return 0
	if seat == 1:
		return 3
	return 1

func _seat_username(seat: int) -> String:
	seat = int(seat) % 4
	if seat >= seat_usernames.size():
		return ""
	return str(seat_usernames[seat]).strip_edges()

func _log_entry_acting_seat(entry: Dictionary) -> int:
	var half: int = int(entry.get("half", 0))
	var who := str(entry.get("seat", "player"))
	if half == MangqiFourMatchRules.Half.LEFT:
		return 0 if who == "player" else 1
	return 2 if who == "player" else 3

static func _move_is_river_cross(mv: MangqiMove) -> bool:
	if mv == null or mv.is_flip:
		return false
	return (mv.from_x == 3 and mv.to_x == 4) or (mv.from_x == 4 and mv.to_x == 3)

## Named human at human_seat has themselves crossed on their own phase (not an AI teammate).
func _named_human_has_crossed_on_own_phase(human_seat: int) -> bool:
	var u := _seat_username(human_seat)
	if u == "":
		return false
	for entry in _ply_log:
		if not (entry is Dictionary):
			continue
		if not _move_is_river_cross(entry.get("move") as MangqiMove):
			continue
		if _log_entry_acting_seat(entry) == int(human_seat) % 4:
			return true
	return false

## If this empty seat is an AI teammate of a human who has already crossed on their own phase, that human takes over.
func _takeover_controller_for_empty_ai_teammate(seat: int) -> String:
	if not empty_seats_are_ai:
		return ""
	if _seat_username(seat) != "":
		return ""
	var mate: int = _teammate_seat(seat)
	var mu := _seat_username(mate)
	if mu == "":
		return ""
	if not _named_human_has_crossed_on_own_phase(mate):
		return ""
	return mu

func try_player_move(move: MangqiMove) -> bool:
	if not has_started or is_finished() or move == null:
		return false
	if _pending_draw_offer:
		return false
	if not is_human_to_move():
		return false
	return _commit_move(move)

func request_ai_move() -> bool:
	if not needs_ai_move():
		return false
	if _ai == null:
		_ai = MangqiFourAi.new(_rng, ai_level)
	rules.resolve_passes()
	if not needs_ai_move():
		return true
	# Sai「對方翻後必吃」：上一手他色翻子
	if _ai != null and _ai._sai != null:
		_ai._sai.last_opp_move = null
		if not _ply_log.is_empty():
			var _e: Dictionary = _ply_log[_ply_log.size() - 1]
			if bool(_e.get("is_flip", false)) and _e.has("move"):
				var _prev_side: int = int(_e.get("side", -1))
				var _cur_side: int = rules.acting_color()
				if _prev_side >= 0 and _cur_side >= 0 and _prev_side != _cur_side:
					_ai._sai.last_opp_move = _e["move"]
	var move: MangqiMove = _ai.choose_move(rules)
	if move == null:
		rules.advance_phase()
		rules.resolve_passes()
		return true
	return _commit_move(move)

func resign_current() -> void:
	if not has_started or is_finished():
		return
	_pending_draw_offer = false
	var resigning_player: bool = rules.current_actor_is_player()
	if mode == Mode.PVAI:
		resigning_player = true
	rules.resign(resigning_player)
	_settle_elo_if_needed()

func can_offer_draw() -> bool:
	return (
		has_started
		and not is_finished()
		and not _pending_draw_offer
		and rules.draw_offer != null
		and rules.draw_offer.can_offer_draw()
	)

func has_pending_draw_offer() -> bool:
	return _pending_draw_offer

func offer_draw() -> bool:
	if not can_offer_draw():
		return false
	if mode == Mode.PVAI and not rules.current_actor_is_player():
		return false
	_pending_draw_offer = true
	_draw_offerer_is_player = rules.current_actor_is_player()
	return true

func accept_draw() -> bool:
	if not has_started or _elo_settled:
		return false
	if rules.draw_offer != null and rules.draw_offer.should_force_draw():
		rules.accept_draw()
		_pending_draw_offer = false
		_settle_elo_if_needed()
		return true
	if is_finished():
		return false
	if _pending_draw_offer or (rules.draw_offer != null and rules.draw_offer.can_offer_draw()):
		if not rules.accept_draw():
			return false
		_pending_draw_offer = false
		_settle_elo_if_needed()
		return true
	return false

func reject_draw() -> void:
	if not has_started or not _pending_draw_offer:
		return
	rules.reject_draw()
	_pending_draw_offer = false

func human_won() -> bool:
	if not is_finished() or mode != Mode.PVAI or not rules.colors_assigned:
		return false
	var outcome := rules.get_outcome()
	if outcome == MangqiWinCondition.Outcome.DRAW or outcome == MangqiWinCondition.Outcome.NONE:
		return false
	if outcome == MangqiWinCondition.Outcome.RED_WIN:
		return rules.player_color == MangqiPiece.ColorSide.RED
	if outcome == MangqiWinCondition.Outcome.BLACK_WIN:
		return rules.player_color == MangqiPiece.ColorSide.BLACK
	return false

func human_lost() -> bool:
	if not is_finished() or mode != Mode.PVAI:
		return false
	var outcome := rules.get_outcome()
	if outcome == MangqiWinCondition.Outcome.DRAW or outcome == MangqiWinCondition.Outcome.NONE:
		return false
	return not human_won()

func outcome_text() -> String:
	var outcome := rules.get_outcome()
	if outcome == MangqiWinCondition.Outcome.DRAW:
		if rules.draw_offer != null and rules.draw_offer.should_force_draw():
			return "和局"
		return "和棋"
	if outcome == MangqiWinCondition.Outcome.NONE:
		return ""
	if mode == Mode.PVP:
		if rules.lost_by_chase:
			return "長捉落敗"
		var winner_is_player: bool = (
			(outcome == MangqiWinCondition.Outcome.RED_WIN and rules.player_color == MangqiPiece.ColorSide.RED)
			or (outcome == MangqiWinCondition.Outcome.BLACK_WIN and rules.player_color == MangqiPiece.ColorSide.BLACK)
		)
		if not rules.colors_assigned:
			return "對局結束"
		var name := human_display_name if winner_is_player else opponent_display_name
		return "（%s）贏了！" % name
	if human_won():
		return "你贏了！"
	if human_lost():
		if rules.lost_by_chase:
			return "長捉落敗"
		return "你輸了！"
	if rules.lost_by_chase:
		return "長捉落敗"
	return ""

func turn_who_label() -> String:
	if not has_started:
		return "尚未開局"
	if is_finished():
		return "結束"
	var pname := human_display_name if human_display_name != "" else "你"
	var oname := opponent_display_name if opponent_display_name != "" else "對手"
	if mode == Mode.PVAI and not rules.current_actor_is_player():
		oname = "電腦"
	return rules.phase_status_line(pname, oname)

## Before first flip: 色未定 (no 紅/黑). After: the human to move sees their own colour.
func color_status_text() -> String:
	if rules == null or not rules.colors_assigned:
		return "色未定"
	var side := rules.player_color
	if mode == Mode.PVP and not rules.current_actor_is_player():
		side = rules.opponent_color
	if side == MangqiPiece.ColorSide.RED:
		return "你是紅棋"
	if side == MangqiPiece.ColorSide.BLACK:
		return "你是黑棋"
	return "色未定"

func seat_label() -> String:
	if not rules.colors_assigned:
		return "色未定"
	var h := "紅" if rules.player_color == MangqiPiece.ColorSide.RED else "黑"
	var a := "紅" if rules.opponent_color == MangqiPiece.ColorSide.RED else "黑"
	if mode == Mode.PVP:
		return "玩家1執%s／玩家2執%s" % [h, a]
	return "你執%s／電腦執%s" % [h, a]

static func warning_banner_text(chase_warned: bool, draw: MangqiDrawOffer, chase_warn_count: int = 0) -> String:
	var lines: PackedStringArray = PackedStringArray()
	if chase_warned and not MangqiChaseDelay.CHASE_WARNINGS_PAUSED:
		var n: int = chase_warn_count if chase_warn_count > 0 else 1
		lines.append(MangqiChaseDelay.warning_label(n))
	if draw != null and draw.non_capture_move_count == MangqiDrawOffer.NON_CAPTURE_THRESHOLD:
		if draw.should_force_draw():
			lines.append("和局")
		elif draw.condition_met_count == 1:
			lines.append("和局警告（1/3）")
		elif draw.condition_met_count == 2:
			lines.append("和局警告（2/3）")
	return "\n".join(lines)

func elo_settled() -> bool:
	return _elo_settled

func runtime_for_current_phase() -> MangqiCornerCastRuntime:
	if rules == null:
		return null
	match rules.phase:
		MangqiFourMatchRules.Phase.PLAYER_LEFT:
			return _rt_player_left
		MangqiFourMatchRules.Phase.OPP_LEFT:
			return _rt_opp_left
		MangqiFourMatchRules.Phase.PLAYER_RIGHT:
			return _rt_player_right
		_:
			return _rt_opp_right

func runtime_player_left() -> MangqiCornerCastRuntime:
	return _rt_player_left

func runtime_player_right() -> MangqiCornerCastRuntime:
	return _rt_player_right

func runtime_for_seat(seat: int) -> MangqiCornerCastRuntime:
	match int(seat) % 4:
		0:
			return _rt_player_left
		1:
			return _rt_opp_left
		2:
			return _rt_player_right
		_:
			return _rt_opp_right

## Empty if this runtime may act now. Otherwise a short refusal.
func skill_gate(rt: MangqiCornerCastRuntime) -> String:
	if rt == null or rules == null:
		return "現在只能用本半技能"
	if mode == Mode.PVAI and not rules.current_actor_is_player():
		return "現在只能用本半技能"
	if rt != runtime_for_current_phase():
		return "現在只能用本半技能"
	return ""

func try_active_peek() -> Dictionary:
	var rt := runtime_for_current_phase()
	var gate := skill_gate(rt)
	if gate != "":
		return {"ok": false, "reason": gate}
	if rt.character_id != MangqiCornerCast.Id.AJI:
		return {"ok": false, "reason": "現在只能用本半技能"}
	# 窺車目標＝整盤暗車（對齊 PHASE2／經典）；半盤閘門只限「誰、何時」可按。
	return rt.try_peek_hidden_chariot(rules.board)

func try_active_undo() -> Dictionary:
	# Prefer current-phase LONGGE; else any half-bound LONGGE with a valid plan (classic-like).
	var rt := runtime_for_current_phase()
	if rt == null or rt.character_id != MangqiCornerCast.Id.LONGGE or rt.undo_uses_left <= 0:
		rt = undo_runtime_available()
	if rt == null:
		return {"ok": false, "reason": "沒有可回的一手"}
	return rt.try_undo_one_ply(self)

func current_cast_entry() -> Dictionary:
	var rt := runtime_for_current_phase()
	if rt == null:
		return {}
	return MangqiCornerCast.entry(rt.character_id)

func skill_undo_block_reason(asker = null) -> String:
	# Undo is half-bound (阿隆哥只回自己那半) but not phase-gated — same idea as classic:
	# may rewind after own move while the other seat on that half has not yet replied,
	# or rewind the pair after they replied. Peek stays phase-gated via skill_gate.
	if asker == null or asker.character_id != MangqiCornerCast.Id.LONGGE:
		return "僅阿隆哥可回棋"
	if mode == Mode.PVAI and _seat_of_runtime(asker) != "player":
		return "現在只能用本半技能"
	var half := _half_of_runtime(asker)
	var seat := _seat_of_runtime(asker)
	return str(_undo_plan(half, seat).get("reason", ""))

func undo_last_owned_ply(asker = null) -> int:
	if asker == null:
		return 0
	if skill_undo_block_reason(asker) != "":
		return 0
	var half := _half_of_runtime(asker)
	var seat := _seat_of_runtime(asker)
	var plan: Dictionary = _undo_plan(half, seat)
	if not bool(plan.get("ok", false)):
		return 0
	_apply_half_undo(plan)
	_pending_draw_offer = false
	last_chase_warned = false
	return int(plan.get("plies", 1))

## LONGGE on a player half (PvAI) or either seat (PvP) with a valid undo plan.
func undo_runtime_available() -> MangqiCornerCastRuntime:
	var cands: Array = []
	if mode == Mode.PVAI:
		cands = [_rt_player_left, _rt_player_right]
	else:
		cands = [_rt_player_left, _rt_opp_left, _rt_player_right, _rt_opp_right]
	for rt in cands:
		if rt == null or rt.character_id != MangqiCornerCast.Id.LONGGE or rt.undo_uses_left <= 0:
			continue
		if skill_undo_block_reason(rt) != "":
			continue
		return rt
	return null

func _commit_move(move: MangqiMove) -> bool:
	var snap: Dictionary = rules.capture_undo_snapshot()
	var before: MangqiBoard = snap["board"]
	var half: int = rules.current_half()
	var seat := "player" if rules.current_actor_is_player() else "opp"
	var side: int = rules.acting_color()
	var warn_before: int = rules.chase_delay.warning_count if rules.chase_delay != null else 0
	last_chase_warned = false
	for rt in [_rt_player_left, _rt_opp_left, _rt_player_right, _rt_opp_right]:
		if rt != null:
			rt.last_flip_weighted = false
	if not rules.try_play_move(move):
		return false
	var recorded := MangqiMove.new(move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture)
	_ply_log.append({
		"snap": snap,
		"half": half,
		"seat": seat,
		"is_flip": move.is_flip,
		"was_capture": move.is_capture and not move.is_flip,
		"side": side,
		"move": recorded,
		"diffs": _cell_diffs(before, rules.board),
	})
	if rules.chase_delay != null and rules.chase_delay.warning_count > warn_before:
		last_chase_warned = true
	_settle_elo_if_needed()
	return true

func _on_before_flip(move: MangqiMove) -> void:
	if move == null or not move.is_flip:
		return
	var rt := runtime_for_current_phase()
	if rt == null or rt.character_id != MangqiCornerCast.Id.LETIAN:
		return
	var own: int = rules.acting_color()
	if own < 0:
		return
	var bounds: Array = _half_bounds(rules.current_half())
	rt.last_flip_weighted = rt.apply_major_flip_bias(
		rules.board, move.from_x, move.from_y, own, _rng, int(bounds[0]), int(bounds[1])
	)

func _undo_plan(half: int, seat: String) -> Dictionary:
	var idxs: Array = []
	for i in _ply_log.size():
		if int(_ply_log[i]["half"]) == half:
			idxs.append(i)
	if idxs.is_empty():
		return {"ok": false, "reason": "沒有可回的一手"}
	if is_finished():
		return {"ok": false, "reason": "對局已結束，不可回棋"}
	var last: Dictionary = _ply_log[int(idxs[idxs.size() - 1])]
	if str(last.get("seat", "")) == seat:
		if bool(last.get("is_flip", false)):
			return {"ok": false, "reason": "不可悔翻子定色"}
		return {"ok": true, "reason": "", "snap": last["snap"], "indices": [int(idxs[idxs.size() - 1])], "plies": 1}
	if bool(last.get("is_flip", false)):
		return {"ok": false, "reason": "對方這步是翻棋，不可回棋"}
	if idxs.size() < 2:
		return {"ok": false, "reason": "沒有可回的一手"}
	var prev_i: int = int(idxs[idxs.size() - 2])
	var prev: Dictionary = _ply_log[prev_i]
	if str(prev.get("seat", "")) != seat:
		return {"ok": false, "reason": "沒有可回的一手"}
	if bool(prev.get("is_flip", false)):
		return {"ok": false, "reason": "不可悔翻子定色"}
	return {
		"ok": true,
		"reason": "",
		"snap": prev["snap"],
		"indices": [prev_i, int(idxs[idxs.size() - 1])],
		"plies": 2,
	}

func _apply_half_undo(plan: Dictionary) -> void:
	var indices: Array = plan["indices"]
	var start: int = int(indices[0])
	for raw in indices:
		if int(raw) < start:
			start = int(raw)
	var removed := {}
	for raw2 in indices:
		removed[int(raw2)] = true
	var has_later := false
	for i in range(start + 1, _ply_log.size()):
		if not removed.has(i):
			has_later = true
			break
	var snap: Dictionary = plan["snap"]
	if not has_later:
		rules.restore_undo_snapshot(snap)
		_ply_log = _ply_log.slice(0, start)
		return
	# Other half already moved after this group: replay only that half's cell diffs.
	var b: MangqiBoard = (snap["board"] as MangqiBoard).clone()
	if rules.chase_delay == null:
		rules.chase_delay = MangqiChaseDelay.new()
	rules.chase_delay.import_state(snap.get("chase", {}))
	if rules.draw_offer == null:
		rules.draw_offer = MangqiDrawOffer.new()
	rules.draw_offer.import_state(snap.get("draw", {}))
	rules._chase_offender = int(snap.get("chase_offender", -1))
	rules._forced_outcome = MangqiWinCondition.Outcome.NONE
	rules.import_crossed_ids(snap.get("crossed_ids", []))
	var kept := 0
	for i in range(start, _ply_log.size()):
		if removed.has(i):
			continue
		kept += 1
		var entry: Dictionary = _ply_log[i]
		var side := int(entry.get("side", -1))
		var mv: MangqiMove = entry.get("move")
		var colors_before := bool((entry["snap"] as Dictionary).get("colors_assigned", false))
		if colors_before and side >= 0 and mv != null:
			var warned := rules.chase_delay.observe_before_move(b, mv, side)
			if warned:
				rules._settle_chase_warning(side, true)
		for d in entry["diffs"]:
			b.set_piece(int(d["x"]), int(d["y"]), _clone_piece(d["after"]))
		if mv != null and _move_is_river_cross(mv):
			var arrived: MangqiPiece = b.get_piece(mv.to_x, mv.to_y)
			if arrived != null:
				rules.mark_piece_crossed(arrived.id)
		var was_cap := bool(entry.get("was_capture", false))
		rules.draw_offer.on_move(was_cap)
		if was_cap:
			rules.chase_delay.reset()
			rules._chase_offender = -1
		if rules.draw_offer.should_force_draw():
			rules._forced_outcome = MangqiWinCondition.Outcome.DRAW
		elif rules._forced_outcome == MangqiWinCondition.Outcome.NONE:
			var board_out := MangqiFourMatchRules.board_decisive_outcome(b)
			if board_out != MangqiWinCondition.Outcome.NONE:
				rules._forced_outcome = board_out
	rules.board = b
	rules.plies_played = int(snap.get("plies_played", 0)) + kept
	var kept_log: Array = []
	for j in _ply_log.size():
		if not removed.has(j):
			kept_log.append(_ply_log[j])
	_ply_log = kept_log

func _bind_cast() -> void:
	_rt_player_left = null
	_rt_opp_left = null
	_rt_player_right = null
	_rt_opp_right = null
	if not cast_ids_are_distinct(cast_ids):
		return
	_rt_player_left = MangqiCornerCastRuntime.new()
	_rt_opp_left = MangqiCornerCastRuntime.new()
	_rt_player_right = MangqiCornerCastRuntime.new()
	_rt_opp_right = MangqiCornerCastRuntime.new()
	_rt_player_left.reset_for_match(int(cast_ids[0]))
	_rt_opp_left.reset_for_match(int(cast_ids[1]))
	_rt_player_right.reset_for_match(int(cast_ids[2]))
	_rt_opp_right.reset_for_match(int(cast_ids[3]))

func _half_of_runtime(asker) -> int:
	if asker != null and (asker == _rt_player_left or asker == _rt_opp_left):
		return MangqiFourMatchRules.Half.LEFT
	return MangqiFourMatchRules.Half.RIGHT

func _seat_of_runtime(asker) -> String:
	if asker != null and (asker == _rt_player_left or asker == _rt_player_right):
		return "player"
	return "opp"

func _half_bounds(half: int) -> Array:
	if half == MangqiFourMatchRules.Half.LEFT:
		return [0, 3]
	return [4, 7]

func _cell_diffs(before: MangqiBoard, after: MangqiBoard) -> Array:
	var diffs: Array = []
	if before == null or after == null:
		return diffs
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var a: MangqiPiece = before.get_piece(x, y)
			var b: MangqiPiece = after.get_piece(x, y)
			if _piece_sig(a) == _piece_sig(b):
				continue
			diffs.append({
				"x": x,
				"y": y,
				"before": _clone_piece(a),
				"after": _clone_piece(b),
				"after_id": -1 if b == null else b.id,
			})
	return diffs

func _piece_sig(p: MangqiPiece) -> String:
	if p == null:
		return ""
	return "%d:%s:%s" % [p.id, str(p.is_revealed), str(p.is_on_board)]

func _clone_piece(p: MangqiPiece) -> MangqiPiece:
	if p == null:
		return null
	var np := MangqiPiece.new(p.type, p.color, p.is_revealed)
	np.is_on_board = p.is_on_board
	np.id = p.id
	return np

func _settle_elo_if_needed() -> void:
	# 2026-11-14: 勝負不再計分；不計算、不寫回 Elo。
	return
