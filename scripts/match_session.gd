## Match session: PvAI or local PvP. Elo settled once on finish (Unity-aligned).
## PvAI: 玩家執首翻；首翻開何色即執何色；AI 執另一色. K=24 vs AI virtual ratings.
## Local PvP: both seats human (real accounts); K=32. Chase-3 + draw offer wired.
class_name MangqiMatchSession
extends RefCounted

enum AiLevel { EASY, MID, HARD, HIDDEN, SAI, GEMINI, DOUBAO, DIFF1, DIFF2, DIFF3, DIFF4, DIFF5, CHAO_SAI }
enum Mode { PVAI, PVP }

## Player rating required to unlock Hidden AI (perfect info).
const HIDDEN_UNLOCK_RATING := 1500

var rules: MangqiMatchRules
var mode: Mode = Mode.PVAI
var ai_level: AiLevel = AiLevel.MID
var has_started: bool = false
## 人類所執之色（PvAI）；首翻前 -1。
var human_color: int = -1
## AI 所執之色（PvAI）；首翻前 -1。
var ai_color: int = -1
var human_opens_first_flip: bool = true
var _ai = null
var _rng: RandomNumberGenerator

## Elo inputs — PvP: red slot = Player A, black slot = Player B (Unity convention).
var red_rating: int = MangqiEloCalculator.STARTING_RATING
var black_rating: int = MangqiEloCalculator.STARTING_RATING
## Display names for overlays (PvP / PvAI)
var red_display_name: String = "紅方"
var black_display_name: String = "黑方"
var human_display_name: String = "你"
var ai_display_name: String = "電腦"
## Deprecated: king/challenge path removed; always false (kept for save/API compat).
var is_sai_challenge: bool = false
var sai_threshold: int = -1
## Account usernames (PvP seats); empty if unset.
var player_a_username: String = ""
var player_b_username: String = ""

## Elo outputs (settled once)
var _elo_settled: bool = false
var new_rating_red = null  # int or null
var new_rating_black = null
var rating_delta_red = null
var rating_delta_black = null

## Draw offer pending (session-level UI state)
var _pending_draw_offer: bool = false
var _draw_offerer: int = -1  # ColorSide or -1
## Last chase warn event for UI flash (warning count after last warn)
var last_chase_warned: bool = false

## Phase-2 四角投能 runtime.
var skills: MangqiCornerCastRuntime = MangqiCornerCastRuntime.new()
var selected_character_id: int = MangqiCornerCast.DEFAULT_ID
## PvP seat B. -1 in PvAI (AI has no character). Never equal to seat A.
var skills_b: MangqiCornerCastRuntime = null
var selected_character_b_id: int = -1
## Ply log for 阿隆哥. Each entry is the state BEFORE that ply.
## seat: "a" / "b" / "opp" (AI). Undo rewinds only the latest group, then drops the log
## so earlier groups cannot be rewound. _ply_* mirrors the latest entry (peek UI).
var _ply_log: Array = []
var _ply_snap = null
var _ply_by_owner: bool = false
var _ply_seat: String = ""
var _ply_is_flip: bool = false
## 最近一手（人／AI）；供 Sai「對方翻後必吃」讀上一手。
var _last_move: MangqiMove = null

func _init() -> void:
	rules = MangqiMatchRules.new()
	_rng = RandomNumberGenerator.new()
	_rng.randomize()
	skills = MangqiCornerCastRuntime.new()
	skills.reset_for_match(selected_character_id)

func start_match(level: AiLevel, match_mode: Mode = Mode.PVAI) -> void:
	mode = match_mode
	ai_level = level
	_rng.randomize()
	rules = MangqiMatchRules.new()
	rules.before_flip_hook = Callable(self, "_on_before_flip")
	rules.start_new_match(_rng)
	_ply_log = []
	_ply_snap = null
	_ply_by_owner = false
	_ply_seat = ""
	_ply_is_flip = false
	_last_move = null
	human_color = -1
	ai_color = -1
	human_opens_first_flip = true
	_elo_settled = false
	new_rating_red = null
	new_rating_black = null
	rating_delta_red = null
	rating_delta_black = null
	_pending_draw_offer = false
	_draw_offerer = -1
	last_chase_warned = false
	if skills == null:
		skills = MangqiCornerCastRuntime.new()
	skills.reset_for_match(selected_character_id)
	if selected_character_b_id >= 0 and selected_character_b_id != selected_character_id:
		if skills_b == null:
			skills_b = MangqiCornerCastRuntime.new()
		skills_b.reset_for_match(selected_character_b_id)
	else:
		selected_character_b_id = -1
		skills_b = null
	_ai = null
	if mode == Mode.PVAI:
		match level:
			AiLevel.EASY:
				_ai = MangqiEasyAi.new(_rng)
			AiLevel.MID:
				_ai = MangqiMidAi.new(_rng)
			AiLevel.HARD:
				# Classic HARD (UI「Sai」) uses MangqiSaiAi.
				_ai = MangqiSaiAi.new(_rng)
			AiLevel.HIDDEN:
				# Jacky 2026-10-31: Hidden 暫＝Sai 引擎（完美資訊 MangqiHiddenAi 停用）。
				_ai = MangqiSaiAi.new(_rng)
			AiLevel.SAI:
				# Legacy enum kept for smoke/API; UI no longer offers king/challenge path.
				_ai = MangqiSaiAi.new(_rng)
			AiLevel.GEMINI:
				# 2026-11-14：新經典 Gemini 引擎（不再相容映射 Grok）
				_ai = MangqiGeminiAi.new(_rng)
			AiLevel.DOUBAO:
				_ai = MangqiDoubaoAi.new(_rng)
			AiLevel.DIFF1:
				_ai = MangqiScaledAi.new(_rng, 1)
			AiLevel.DIFF2:
				_ai = MangqiScaledAi.new(_rng, 2)
			AiLevel.DIFF3:
				_ai = MangqiScaledAi.new(_rng, 3)
			AiLevel.DIFF4:
				_ai = MangqiScaledAi.new(_rng, 4)
			AiLevel.DIFF5:
				_ai = MangqiScaledAi.new(_rng, 5)
			AiLevel.CHAO_SAI:
				# 超 Sai＝chao_sai：Sai≥20→DIFF5（handoff_enabled=true）；首20＝REWRITE_V2
				var _chao := MangqiSaiAi.new(_rng)
				_chao.handoff_enabled = true
				_chao.handoff_target = "diff5"
				_ai = _chao
			_:
				_ai = MangqiEasyAi.new(_rng)
		# King-mode / Elo-threshold challenge removed: never treat as sai challenge.
		is_sai_challenge = false
		sai_threshold = -1
		if ai_display_name == "sai":
			ai_display_name = "電腦"
		black_rating = MangqiEloCalculator.get_ai_virtual_rating(level)
	has_started = true

func configure_ratings(p_red: int, p_black: int = MangqiEloCalculator.STARTING_RATING) -> void:
	red_rating = p_red
	if mode == Mode.PVAI:
		black_rating = MangqiEloCalculator.get_ai_virtual_rating(ai_level)
	else:
		black_rating = p_black

func set_character(id: int) -> void:
	selected_character_id = id if MangqiCornerCast.is_valid_id(id) else MangqiCornerCast.DEFAULT_ID
	if skills == null:
		skills = MangqiCornerCastRuntime.new()
	skills.reset_for_match(selected_character_id)
	if selected_character_b_id == selected_character_id:
		selected_character_b_id = -1
		skills_b = null

## PvP seat B. Same id as A, or an invalid id, is rejected (stored as none).
func set_character_b(id: int) -> void:
	if id < 0 or not MangqiCornerCast.is_valid_id(id) or id == selected_character_id:
		selected_character_b_id = -1
		skills_b = null
		return
	selected_character_b_id = id
	if skills_b == null:
		skills_b = MangqiCornerCastRuntime.new()
	skills_b.reset_for_match(selected_character_b_id)

static func pvp_seats_have_distinct_characters(a_id: int, b_id: int) -> bool:
	return MangqiCornerCast.is_valid_id(a_id) and MangqiCornerCast.is_valid_id(b_id) and a_id != b_id

static func difficulty_label(level: AiLevel) -> String:
	match level:
		AiLevel.EASY:
			return "GPT"
		AiLevel.MID:
			return "Grok"
		AiLevel.HARD:
			return "Sai"
		AiLevel.HIDDEN:
			return "隱藏"
		AiLevel.SAI:
			return "sai"
		AiLevel.GEMINI:
			return "Gemini"
		AiLevel.DOUBAO:
			return "豆包"
		AiLevel.DIFF1:
			return "難度1"
		AiLevel.DIFF2:
			return "難度2"
		AiLevel.DIFF3:
			return "難度3"
		AiLevel.DIFF4:
			return "難度4"
		AiLevel.DIFF5:
			return "難5"
		AiLevel.CHAO_SAI:
			return "超 Sai"
		_:
			return "?"

func is_finished() -> bool:
	return has_started and rules.get_outcome() != MangqiWinCondition.Outcome.NONE

func side_to_move() -> MangqiPiece.ColorSide:
	return rules.side_to_move

func colors_assigned() -> bool:
	return rules.colors_assigned

func chase_warning_count() -> int:
	return rules.chase_delay.warning_count

func chase_warning_max() -> int:
	return MangqiChaseDelay.MAX_WARNINGS

func can_offer_draw() -> bool:
	return (
		has_started
		and not is_finished()
		and not _pending_draw_offer
		and rules.draw_offer.can_offer_draw()
	)

func has_pending_draw_offer() -> bool:
	return _pending_draw_offer

func draw_offerer() -> int:
	return _draw_offerer

func is_human_to_move() -> bool:
	if not has_started or is_finished():
		return false
	if _pending_draw_offer:
		return false
	if mode == Mode.PVP:
		return true
	if not rules.colors_assigned:
		return human_opens_first_flip
	return human_color >= 0 and rules.side_to_move == human_color

func needs_ai_move() -> bool:
	if not has_started or is_finished() or mode != Mode.PVAI:
		return false
	if _pending_draw_offer:
		return false
	if not rules.colors_assigned:
		return not human_opens_first_flip
	return ai_color >= 0 and rules.side_to_move == ai_color

func try_player_move(move: MangqiMove) -> bool:
	if not has_started or is_finished() or move == null:
		return false
	if _pending_draw_offer:
		return false
	if not is_human_to_move():
		return false
	last_chase_warned = false
	var warn_before: int = rules.chase_delay.warning_count
	_clear_flip_weight_flags()
	var seat := seat_to_act()
	var snap: Dictionary = rules.capture_undo_snapshot()
	if not rules.try_play_move(move):
		return false
	_last_move = MangqiMove.new(move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture)
	_remember_ply(snap, seat, move.is_flip)
	if rules.chase_delay.warning_count > warn_before:
		last_chase_warned = true
	_sync_seat_colors()
	_settle_elo_if_needed()
	_record_gemini_state()
	return true

func request_ai_move() -> bool:
	if not needs_ai_move() or _ai == null:
		return false
	last_chase_warned = false
	var warn_before: int = rules.chase_delay.warning_count
	_clear_flip_weight_flags()
	var ai_side: MangqiPiece.ColorSide = (
		ai_color if ai_color >= 0 else MangqiPiece.ColorSide.BLACK
	)
	var move: MangqiMove = null
	if _ai is MangqiSaiAi:
		(_ai as MangqiSaiAi).last_opp_move = _last_move
	# Mid／Easy 無 chase 參數；Sai／Scaled／Gemini／Doubao 傳 chase（禁長捉等）。
	if _ai is MangqiSaiAi or _ai is MangqiGeminiAi or _ai is MangqiDoubaoAi or _ai is MangqiScaledAi:
		move = _ai.choose_move(rules.board, ai_side, rules.chase_delay)
	else:
		move = _ai.choose_move(rules.board, ai_side)
	if move == null:
		return false
	if rules.plies_played == 0 and not move.is_flip:
		var legal: Array = rules.get_legal_moves()
		if legal.is_empty():
			return false
		move = legal[0]
	var snap: Dictionary = rules.capture_undo_snapshot()
	var applied: MangqiMove = move
	if not rules.try_play_move(applied):
		var legal2: Array = rules.get_legal_moves()
		if legal2.is_empty():
			return false
		applied = legal2[0]
		if not rules.try_play_move(applied):
			return false
	_last_move = MangqiMove.new(
		applied.from_x, applied.from_y, applied.to_x, applied.to_y, applied.is_flip, applied.is_capture
	)
	_remember_ply(snap, "opp", applied.is_flip)
	if rules.chase_delay.warning_count > warn_before:
		last_chase_warned = true
	_sync_seat_colors()
	_settle_elo_if_needed()
	_record_gemini_state()
	return true


func _record_gemini_state() -> void:
	if _ai is MangqiGeminiAi:
		(_ai as MangqiGeminiAi).record_state(rules.board)

func resign_human() -> void:
	if not has_started or is_finished():
		return
	_clear_pending_draw()
	if mode == Mode.PVP:
		# Local PvP: resign current side to move
		rules.resign(rules.side_to_move)
		_settle_elo_if_needed()
		return
	if human_color < 0:
		human_color = MangqiPiece.ColorSide.RED
		ai_color = MangqiPiece.ColorSide.BLACK
	rules.resign(human_color as MangqiPiece.ColorSide)
	_settle_elo_if_needed()

func offer_draw(offering_side: int = -1) -> bool:
	if not can_offer_draw():
		return false
	_pending_draw_offer = true
	if offering_side < 0:
		offering_side = rules.side_to_move
	_draw_offerer = offering_side
	return true

func accept_draw() -> bool:
	if not has_started or _elo_settled:
		return false
	if rules.draw_offer.should_force_draw():
		rules.accept_draw()
		_clear_pending_draw()
		_settle_elo_if_needed()
		return true
	if is_finished():
		return false
	if _pending_draw_offer or rules.draw_offer.can_offer_draw():
		if not rules.accept_draw():
			return false
		_clear_pending_draw()
		_settle_elo_if_needed()
		return true
	return false

func reject_draw() -> void:
	if not has_started or not _pending_draw_offer:
		return
	rules.reject_draw()
	_clear_pending_draw()

func warn_chase_delay(offending_side: int) -> void:
	if not has_started or is_finished():
		return
	rules.warn_chase_delay(offending_side as MangqiPiece.ColorSide)
	_settle_elo_if_needed()

func human_won() -> bool:
	if not is_finished() or mode != Mode.PVAI:
		return false
	var outcome := rules.get_outcome()
	var human_side: int = human_color if human_color >= 0 else MangqiPiece.ColorSide.RED
	if outcome == MangqiWinCondition.Outcome.DRAW:
		return false
	if outcome == MangqiWinCondition.Outcome.RED_WIN:
		return human_side == MangqiPiece.ColorSide.RED
	if outcome == MangqiWinCondition.Outcome.BLACK_WIN:
		return human_side == MangqiPiece.ColorSide.BLACK
	return false

func human_lost() -> bool:
	if not is_finished() or mode != Mode.PVAI:
		return false
	var outcome := rules.get_outcome()
	if outcome == MangqiWinCondition.Outcome.DRAW or outcome == MangqiWinCondition.Outcome.NONE:
		return false
	return not human_won()

func winning_side() -> int:
	## Returns ColorSide or -1 for draw/none.
	var outcome := rules.get_outcome()
	match outcome:
		MangqiWinCondition.Outcome.RED_WIN:
			return MangqiPiece.ColorSide.RED
		MangqiWinCondition.Outcome.BLACK_WIN:
			return MangqiPiece.ColorSide.BLACK
		_:
			return -1

func winner_display_name() -> String:
	var side := winning_side()
	if side < 0:
		return ""
	if mode == Mode.PVAI:
		if human_color >= 0 and side == human_color:
			return human_display_name
		return ai_display_name
	if side == MangqiPiece.ColorSide.RED:
		return red_display_name
	return black_display_name

func outcome_text() -> String:
	var outcome := rules.get_outcome()
	if outcome == MangqiWinCondition.Outcome.DRAW:
		if rules.draw_offer.should_force_draw() or rules.draw_offer.condition_met_count >= 3:
			return "強制和棋"
		return "和棋"
	if outcome == MangqiWinCondition.Outcome.NONE:
		return ""
	if mode == Mode.PVP:
		if rules.lost_by_chase:
			return "長捉落敗"
		var name := winner_display_name()
		return "（%s）贏了！" % name
	if human_won():
		return "棋王點頭" if is_sai_challenge else "你贏了！"
	if human_lost():
		if is_sai_challenge:
			return "棋王收下了"
		if rules.lost_by_chase:
			return "長捉落敗"
		return "你輸了！"
	return ""

func seat_label() -> String:
	if mode == Mode.PVP:
		if not rules.colors_assigned:
			return "執色未定（待首翻）｜紅：%s／黑：%s" % [red_display_name, black_display_name]
		return "紅：%s／黑：%s" % [red_display_name, black_display_name]
	if human_color < 0 or ai_color < 0:
		return "執色未定（待首翻）"
	var h := "紅" if human_color == MangqiPiece.ColorSide.RED else "黑"
	var a := "紅" if ai_color == MangqiPiece.ColorSide.RED else "黑"
	return "你執%s／%s 執%s" % [h, ai_display_name, a]

func turn_who_label() -> String:
	if not rules.colors_assigned:
		return "首翻（色未定）"
	var side := rules.side_to_move
	var color := "紅" if side == MangqiPiece.ColorSide.RED else "黑"
	if mode == Mode.PVP:
		var name := red_display_name if side == MangqiPiece.ColorSide.RED else black_display_name
		return "%s（%s）" % [color, name]
	if human_color >= 0 and side == human_color:
		return "%s（你）" % color
	if ai_color >= 0 and side == ai_color:
		return "%s（%s）" % [color, ai_display_name]
	return "%s方" % color

static func is_hidden_unlocked(_player_rating: int) -> bool:
	# Jacky 2026-10-31: Hidden 暫免積分解鎖，一律可選（常數 1500 仍保留作 Elo／歷史）。
	return true

func ai_level_label() -> String:
	return difficulty_label(ai_level)

func mode_label() -> String:
	return "本地雙人" if mode == Mode.PVP else "PvAI"

func elo_settled() -> bool:
	return _elo_settled

func player_new_rating_for_persist() -> Variant:
	## PvAI: human rating lives in new_rating_red slot (Unity convention).
	## PvP: return null here; caller uses new_rating_red / new_rating_black.
	if not _elo_settled:
		return null
	if mode == Mode.PVAI:
		return new_rating_red
	return null

func skill_undo_block_reason(asker = null) -> String:
	return str(_undo_plan(_seat_of_runtime(asker)).get("reason", ""))

## 0 = refused. 1 = opponent has not moved, rewind own last move/capture only.
## 2 = opponent already played a move/capture; rewind that reply and own previous ply together.
## Caller stops any pending AI move on success. Refusal does not change the board.
func undo_last_owned_ply(asker = null) -> int:
	var plan: Dictionary = _undo_plan(_seat_of_runtime(asker))
	if not bool(plan.get("ok", false)):
		return 0
	rules.restore_undo_snapshot(plan["snap"])
	# One group only — earlier plies stay on the board but cannot be rewound.
	_ply_log = []
	_ply_snap = null
	_ply_by_owner = false
	_ply_seat = ""
	_ply_is_flip = false
	_last_move = null
	_clear_pending_draw()
	last_chase_warned = false
	return int(plan.get("plies", 1))

## Latest group the asker may rewind. Opponent flip, or own flip inside the group, refuses all of it.
func _undo_plan(seat: String) -> Dictionary:
	if _ply_log.is_empty():
		return {"ok": false, "reason": "沒有可回的一手"}
	if is_finished():
		return {"ok": false, "reason": "對局已結束，不可回棋"}
	var last: Dictionary = _ply_log[_ply_log.size() - 1]
	if str(last.get("seat", "")) == seat:
		if bool(last.get("is_flip", false)):
			return {"ok": false, "reason": "不可悔翻子定色"}
		return {"ok": true, "reason": "", "snap": last["snap"], "plies": 1}
	if bool(last.get("is_flip", false)):
		return {"ok": false, "reason": "對方這步是翻棋，不可回棋"}
	if _ply_log.size() < 2:
		return {"ok": false, "reason": "沒有可回的一手"}
	var prev: Dictionary = _ply_log[_ply_log.size() - 2]
	if str(prev.get("seat", "")) != seat:
		return {"ok": false, "reason": "沒有可回的一手"}
	if bool(prev.get("is_flip", false)):
		return {"ok": false, "reason": "不可悔翻子定色"}
	return {"ok": true, "reason": "", "snap": prev["snap"], "plies": 2}

func _remember_ply(snap: Dictionary, seat: String, is_flip: bool) -> void:
	_ply_log.append({"snap": snap, "seat": seat, "is_flip": is_flip})
	_ply_snap = snap
	_ply_seat = seat
	_ply_by_owner = seat == "a"
	_ply_is_flip = is_flip

func _seat_of_runtime(asker) -> String:
	if asker != null and skills_b != null and asker == skills_b:
		return "b"
	return "a"

func _clear_flip_weight_flags() -> void:
	if skills != null:
		skills.last_flip_weighted = false
	if skills_b != null:
		skills_b.last_flip_weighted = false

func flip_was_weighted() -> bool:
	if skills != null and skills.last_flip_weighted:
		return true
	if skills_b != null and skills_b.last_flip_weighted:
		return true
	return false

## "a" = human / Player A, "b" = Player B, "" = AI (no character).
func seat_to_act() -> String:
	if not has_started or rules == null:
		return ""
	if mode == Mode.PVAI:
		return "a" if is_human_to_move() else ""
	if not rules.colors_assigned:
		return "a"
	if int(rules.side_to_move) == int(rules.first_mover_color):
		return "a"
	return "b"

func color_for_seat(seat: String) -> int:
	if seat == "a":
		if mode == Mode.PVAI:
			return human_color
		if rules != null and rules.colors_assigned:
			return rules.first_mover_color
		return -1
	if seat == "b":
		if mode != Mode.PVP or rules == null or not rules.colors_assigned:
			return -1
		return (
			MangqiPiece.ColorSide.BLACK
			if rules.first_mover_color == MangqiPiece.ColorSide.RED
			else MangqiPiece.ColorSide.RED
		)
	return -1

func runtime_for_seat(seat: String) -> MangqiCornerCastRuntime:
	if seat == "a":
		return skills
	if seat == "b":
		return skills_b
	return null

func peek_runtime_available() -> MangqiCornerCastRuntime:
	var seats: Array = []
	var acting := seat_to_act()
	if acting != "":
		seats.append(acting)
	if (_ply_seat == "a" or _ply_seat == "b") and _ply_seat not in seats:
		seats.append(_ply_seat)
	for s in seats:
		var rt: MangqiCornerCastRuntime = runtime_for_seat(str(s))
		if rt != null and rt.character_id == MangqiCornerCast.Id.AJI and rt.peek_uses_left > 0:
			return rt
	return null

func undo_runtime_available() -> MangqiCornerCastRuntime:
	for seat in ["a", "b"]:
		var rt: MangqiCornerCastRuntime = runtime_for_seat(str(seat))
		if rt == null or rt.character_id != MangqiCornerCast.Id.LONGGE or rt.undo_uses_left <= 0:
			continue
		if skill_undo_block_reason(rt) != "":
			continue
		return rt
	return null

func _is_skill_owner_turn() -> bool:
	## PvAI: the human owns the selected corner. PvP phase-2: Player A (first flipper).
	if mode == Mode.PVAI:
		return true
	if not rules.colors_assigned:
		return rules.plies_played == 0
	return int(rules.side_to_move) == int(rules.first_mover_color)

func _skill_owner_color() -> int:
	if mode == Mode.PVAI:
		return human_color
	if rules.colors_assigned:
		return rules.first_mover_color
	return -1

func _on_before_flip(move: MangqiMove) -> void:
	_clear_flip_weight_flags()
	if move == null or not move.is_flip:
		return
	var seat := seat_to_act()
	var runtime := runtime_for_seat(seat)
	if runtime == null or runtime.character_id != MangqiCornerCast.Id.LETIAN:
		return
	var own := color_for_seat(seat)
	if own < 0:
		return
	if int(rules.side_to_move) != own:
		return
	runtime.last_flip_weighted = runtime.apply_major_flip_bias(rules.board, move.from_x, move.from_y, own, _rng)

func _clear_pending_draw() -> void:
	_pending_draw_offer = false
	_draw_offerer = -1

func _sync_seat_colors() -> void:
	if mode != Mode.PVAI:
		return
	if not rules.colors_assigned or rules.first_mover_color < 0:
		return
	if human_color >= 0:
		return
	var first: int = rules.first_mover_color
	var second: int = (
		MangqiPiece.ColorSide.BLACK
		if first == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)
	if human_opens_first_flip:
		human_color = first
		ai_color = second
	else:
		ai_color = first
		human_color = second

func _settle_elo_if_needed() -> void:
	# 2026-11-14: 勝負不再計分；保留函式與帳號欄位以免大拆，但不計算、不寫回 Elo。
	return
