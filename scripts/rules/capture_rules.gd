## Capture by rank. 同級互吃; 炮無特殊; 卒可吃將／將不可吃卒（互為例外）.
class_name MangqiCaptureRules
extends RefCounted

static func get_rank(t: MangqiPiece.Type) -> int:
	return int(t)

static func can_capture(attacker: MangqiPiece, defender: MangqiPiece) -> bool:
	if attacker == null or defender == null:
		return false
	if not attacker.is_on_board or not defender.is_on_board:
		return false
	if attacker.color == defender.color:
		return false
	# 卒可吃將
	if attacker.type == MangqiPiece.Type.SOLDIER and defender.type == MangqiPiece.Type.GENERAL:
		return true
	# 將不可吃卒（與卒可吃將互為例外）
	if attacker.type == MangqiPiece.Type.GENERAL and defender.type == MangqiPiece.Type.SOLDIER:
		return false
	# lower rank number = higher; attacker rank <= defender rank can capture (incl. equal)
	return get_rank(attacker.type) <= get_rank(defender.type)

## Strictly higher rank (lower rank number). No 卒/將 exception.
static func outranks_strictly(attacker: MangqiPiece, defender: MangqiPiece) -> bool:
	if attacker == null or defender == null:
		return false
	return get_rank(attacker.type) < get_rank(defender.type)

## Equal or stronger (等級 ≥ 敵). Used for enemy STEP / 踏. No 卒/將 exception.
static func outranks_or_equal(attacker: MangqiPiece, defender: MangqiPiece) -> bool:
	if attacker == null or defender == null:
		return false
	return get_rank(attacker.type) <= get_rank(defender.type)
