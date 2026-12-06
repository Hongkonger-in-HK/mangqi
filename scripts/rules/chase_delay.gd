## 長捉：同一己方棋連續追同一已翻對方棋。
## 同一段連追：streak==5 → 警告 1；streak==10 → 警告 2；streak==15 → 警告 3 並判負。
## 翻棋／換追趕棋／換目標／吃子／不再貼住目標 → streak 歸零。
## 不再因退回本段用過的格立刻警告。不要顯示「追遲」。
class_name MangqiChaseDelay
extends RefCounted

const MAX_WARNINGS := 3
const PURSUIT_STEPS_BEFORE_WARNING := 5
## false = 啟用長捉警告／判負（經典與四人共用）。
const CHASE_WARNINGS_PAUSED := false

var warning_count: int = 0
## 目前追趕中的目標棋子 Id；無則 -1。
var current_pursuit_target_id: int = -1
## 目前追趕棋（己方）Id；無則 -1。
var current_pursuit_chaser_id: int = -1
## 目前追趕方；無則 -1。
var current_pursuit_side: int = -1
var pursuit_streak: int = 0

func add_warning() -> void:
	if CHASE_WARNINGS_PAUSED:
		return
	if warning_count < MAX_WARNINGS:
		warning_count += 1

func is_lost_by_chase_delay() -> bool:
	if CHASE_WARNINGS_PAUSED:
		return false
	return warning_count >= MAX_WARNINGS

func reset() -> void:
	warning_count = 0
	clear_pursuit()

func clear_pursuit() -> void:
	current_pursuit_target_id = -1
	current_pursuit_chaser_id = -1
	current_pursuit_side = -1
	pursuit_streak = 0

## 在套用走法之前觀測；若觸發一警則回傳 true（streak 不因此清零）。
func observe_before_move(board: MangqiBoard, move: MangqiMove, side: int) -> bool:
	if CHASE_WARNINGS_PAUSED:
		return false
	if board == null or move == null:
		return false
	if move.is_flip:
		if current_pursuit_side == side:
			clear_pursuit()
		return false

	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	var dest: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	var is_capture := move.is_capture or (
		dest != null and dest.is_revealed and dest.color != side
	)
	if is_capture or mover == null or not mover.is_revealed:
		if current_pursuit_side == side:
			clear_pursuit()
		return false

	var prefer_id = current_pursuit_target_id if current_pursuit_side == side else -1
	var end_target_id := _find_adjacent_enemy_id(board, move.to_x, move.to_y, side, prefer_id)

	# 落點不再貼住對方明棋 → 中斷本段連追（對方走步不影響己方 streak）
	if end_target_id < 0:
		if current_pursuit_side == side:
			clear_pursuit()
		return false

	var chaser_id: int = mover.id
	# 換邊／換目標／換追趕棋 → 新一段，streak 從 1 起算
	if (
		current_pursuit_side != side
		or current_pursuit_target_id != end_target_id
		or current_pursuit_chaser_id != chaser_id
	):
		clear_pursuit()
		current_pursuit_side = side
		current_pursuit_target_id = end_target_id
		current_pursuit_chaser_id = chaser_id

	pursuit_streak += 1

	# 同一段：第 5／10／15… 步各觸發一警；不清 streak
	if pursuit_streak <= 0 or (pursuit_streak % PURSUIT_STEPS_BEFORE_WARNING) != 0:
		return false
	add_warning()
	return true

func _find_adjacent_enemy_id(board: MangqiBoard, x: int, y: int, side: int, prefer_id: int) -> int:
	var found: int = -1
	var dirs := [[1, 0], [-1, 0], [0, 1], [0, -1]]
	for d in dirs:
		var nx: int = x + d[0]
		var ny: int = y + d[1]
		if not board.is_in_bounds(nx, ny):
			continue
		var n: MangqiPiece = board.get_piece(nx, ny)
		if n == null or not n.is_on_board or not n.is_revealed or n.color == side:
			continue
		if prefer_id >= 0 and n.id == prefer_id:
			return n.id
		if found < 0:
			found = n.id
	return found

static func warning_label(count: int) -> String:
	## UI：長捉警告（n/3）；不要「追遲」。
	var n: int = clampi(count, 1, MAX_WARNINGS)
	return "長捉警告（%d/%d）" % [n, MAX_WARNINGS]


## 非破壞預覽：若下此著會否觸發一警／判負，以及預覽後 streak／警告數。
func preview_observe(board: MangqiBoard, move: MangqiMove, side: int) -> Dictionary:
	var snap: Dictionary = export_state()
	var warned: bool = observe_before_move(board, move, side)
	var out := {
		"warned": warned,
		"warning_count": warning_count,
		"pursuit_streak": pursuit_streak,
		"would_lose": is_lost_by_chase_delay(),
		"same_pursuit": current_pursuit_side == side and pursuit_streak > 0,
	}
	import_state(snap)
	return out

func export_state() -> Dictionary:
	return {
		"warning_count": warning_count,
		"current_pursuit_target_id": current_pursuit_target_id,
		"current_pursuit_chaser_id": current_pursuit_chaser_id,
		"current_pursuit_side": current_pursuit_side,
		"pursuit_streak": pursuit_streak,
	}

func import_state(state: Dictionary) -> void:
	warning_count = int(state.get("warning_count", 0))
	current_pursuit_target_id = int(state.get("current_pursuit_target_id", -1))
	current_pursuit_chaser_id = int(state.get("current_pursuit_chaser_id", -1))
	current_pursuit_side = int(state.get("current_pursuit_side", -1))
	pursuit_streak = int(state.get("pursuit_streak", 0))
