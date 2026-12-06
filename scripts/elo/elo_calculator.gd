## Elo settlement — port of Unity Mangqi.Elo.EloCalculator (locked constants).
class_name MangqiEloCalculator
extends RefCounted

const STARTING_RATING := 1000
const RATING_FLOOR := 100
const K_FACTOR_PVP := 32
const K_FACTOR_PVAI := 24
const AI_EASY_RATING := 1400
const AI_MID_RATING := 1600
const AI_HARD_RATING := 1100
const AI_HIDDEN_RATING := 1500  # RR V2: between Easy(1400) and Grok/MID(1600); UI unlock temporarily free (2026-10-31)
const AI_SAI_RATING := 0  # hidden challenge opponent sai
const AI_GEMINI_RATING := 1200
const AI_DOUBAO_RATING := 900
const AI_DIFF1_RATING := 1000
const AI_DIFF2_RATING := 1150
const AI_DIFF3_RATING := 1300
const AI_DIFF4_RATING := 1450
const AI_DIFF5_RATING := 1550
const AI_CHAO_SAI_RATING := 1550  # 超 Sai（chao_sai／handoff20）；對齊 DIFF5 RR Elo
const SCORE_WIN := 1.0
const SCORE_DRAW := 0.5
const SCORE_LOSS := 0.0

static func expected_score(player_rating: int, opponent_rating: int) -> float:
	return 1.0 / (1.0 + pow(10.0, float(opponent_rating - player_rating) / 400.0))

static func apply_result(player_rating: int, opponent_rating: int, score: float, k_factor: int, rating_floor: int = RATING_FLOOR) -> int:
	var expected := expected_score(player_rating, opponent_rating)
	var next := int(round(float(player_rating) + float(k_factor) * (score - expected)))
	# MidpointRounding.AwayFromZero ≈ round() for positive deltas; clamp floor.
	if next < rating_floor:
		return rating_floor
	return next

static func apply_pvp(player_rating: int, opponent_rating: int, score: float) -> int:
	return apply_result(player_rating, opponent_rating, score, K_FACTOR_PVP)

static func apply_pvai(player_rating: int, opponent_virtual_rating: int, score: float) -> int:
	return apply_result(player_rating, opponent_virtual_rating, score, K_FACTOR_PVAI)

static func get_ai_virtual_rating(level: int) -> int:
	## level: MangqiMatchSession.AiLevel
	match level:
		0:  # EASY
			return AI_EASY_RATING
		1:  # MID
			return AI_MID_RATING
		2:  # HARD
			return AI_HARD_RATING
		3:  # HIDDEN
			return AI_HIDDEN_RATING
		4:  # SAI
			return AI_SAI_RATING
		5:  # GEMINI
			return AI_GEMINI_RATING
		6:  # DOUBAO
			return AI_DOUBAO_RATING
		7:  # DIFF1
			return AI_DIFF1_RATING
		8:  # DIFF2
			return AI_DIFF2_RATING
		9:  # DIFF3
			return AI_DIFF3_RATING
		10:  # DIFF4
			return AI_DIFF4_RATING
		11:  # DIFF5
			return AI_DIFF5_RATING
		12:  # CHAO_SAI
			return AI_CHAO_SAI_RATING
		_:
			return AI_MID_RATING

static func apply_pvai_level(player_rating: int, level: int, score: float) -> int:
	return apply_pvai(player_rating, get_ai_virtual_rating(level), score)

static func score_for_side(side: int, outcome: int) -> float:
	## side: MangqiPiece.ColorSide; outcome: MangqiWinCondition.Outcome
	match outcome:
		MangqiWinCondition.Outcome.DRAW:
			return SCORE_DRAW
		MangqiWinCondition.Outcome.RED_WIN:
			return SCORE_WIN if side == MangqiPiece.ColorSide.RED else SCORE_LOSS
		MangqiWinCondition.Outcome.BLACK_WIN:
			return SCORE_WIN if side == MangqiPiece.ColorSide.BLACK else SCORE_LOSS
		_:
			return SCORE_LOSS
