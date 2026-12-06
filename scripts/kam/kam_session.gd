## 冚棋 session: PvAI or hotseat. Elo only when both real accounts (hotseat) or human logged (PvAI).
## 不掛 CornerCastRuntime／不帶入 selected_character（KAM_QI_SPEC §5.1–5.2：本模式不可用投能）。
class_name MangqiKamSession
extends RefCounted

enum Mode { PVAI, HOTSEAT }
enum AiLevel { EASY, MID, HARD, HIDDEN, GEMINI }

var rules: MangqiKamRules
var mode: Mode = Mode.PVAI
var ai: MangqiKamAi
var ai_level: AiLevel = AiLevel.MID
var human_color: int = MangqiKamPiece.ColorSide.RED
var has_started: bool = false
var rng := RandomNumberGenerator.new()

var player_a_username: String = ""
var player_b_username: String = ""
var red_rating: int = MangqiEloCalculator.STARTING_RATING
var black_rating: int = MangqiEloCalculator.STARTING_RATING
var red_display_name: String = "紅方"
var black_display_name: String = "黑方"
var elo_enabled: bool = false
var _elo_settled: bool = false
var new_rating_red = null
var new_rating_black = null
var rating_delta_red = null
var rating_delta_black = null

func _init() -> void:
	rules = MangqiKamRules.new()
	ai = MangqiKamAi.new()
	rng.randomize()

func start(p_mode: Mode = Mode.PVAI, level: AiLevel = AiLevel.MID) -> void:
	mode = p_mode
	ai_level = level
	ai.level = level
	rules.start_new(rng)
	human_color = MangqiKamPiece.ColorSide.RED
	has_started = true
	_elo_settled = false
	new_rating_red = null
	new_rating_black = null
	rating_delta_red = null
	rating_delta_black = null

func configure_ratings(p_red: int, p_black: int = MangqiEloCalculator.STARTING_RATING) -> void:
	red_rating = p_red
	black_rating = p_black

func is_finished() -> bool:
	return rules != null and rules.is_finished()

func is_human_turn() -> bool:
	if rules == null or rules.is_finished():
		return false
	if mode == Mode.HOTSEAT:
		return true
	return rules.side_to_move == human_color

func try_player_move(move: MangqiKamMove) -> bool:
	if not is_human_turn():
		return false
	var ok := rules.try_apply(move)
	if ok and is_finished():
		_settle_elo_if_needed()
	return ok

func do_ai_move() -> bool:
	if mode != Mode.PVAI or rules.is_finished():
		return false
	if is_human_turn():
		return false
	var mv: MangqiKamMove = ai.choose_move(rules)
	if mv == null:
		return false
	var ok := rules.try_apply(mv)
	if ok and is_finished():
		_settle_elo_if_needed()
	return ok

func resign_human() -> void:
	if rules == null or rules.is_finished():
		return
	if mode == Mode.HOTSEAT:
		rules.resign(rules.side_to_move)
	else:
		rules.resign(human_color)
	_settle_elo_if_needed()

func elo_settled() -> bool:
	return _elo_settled

func _settle_elo_if_needed() -> void:
	# 2026-11-14: 勝負不再計分；不計算、不寫回 Elo。
	return

static func difficulty_label(level: AiLevel) -> String:
	match level:
		AiLevel.EASY: return "GPT"
		AiLevel.MID: return "Grok"
		AiLevel.HARD: return "Sai"
		AiLevel.HIDDEN: return "隱藏"
		AiLevel.GEMINI: return "Gemini"
		_: return "GPT"
