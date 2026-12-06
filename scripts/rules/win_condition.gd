## Win: wipe all opponent pieces / resign / chase-3 (chase via MatchRules when present).
## Capturing 將/帥 alone does NOT end the game — material removal only.
class_name MangqiWinCondition
extends RefCounted

enum Outcome { NONE, RED_WIN, BLACK_WIN, DRAW }

static func evaluate(board: MangqiBoard) -> int:
	if board == null:
		return Outcome.NONE
	var red_count := board.count_pieces(MangqiPiece.ColorSide.RED)
	var black_count := board.count_pieces(MangqiPiece.ColorSide.BLACK)
	if black_count == 0 and red_count > 0:
		return Outcome.RED_WIN
	if red_count == 0 and black_count > 0:
		return Outcome.BLACK_WIN
	if red_count == 0 and black_count == 0:
		return Outcome.DRAW
	return Outcome.NONE

static func on_resign(resigning: MangqiPiece.ColorSide) -> int:
	if resigning == MangqiPiece.ColorSide.RED:
		return Outcome.BLACK_WIN
	return Outcome.RED_WIN
