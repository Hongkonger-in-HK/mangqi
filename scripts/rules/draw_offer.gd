## 和棋提議：連續 40 手無吃子後可提議；拒絕重置連續計數；條件第 3 次達成強制和。
## Port of Unity Mangqi.Rules.DrawOffer. 翻棋不重置、也不算吃子。
class_name MangqiDrawOffer
extends RefCounted

const NON_CAPTURE_THRESHOLD := 40
const FORCE_DRAW_AFTER_OFFERS := 3

var non_capture_move_count: int = 0
var condition_met_count: int = 0

func on_move(was_capture: bool) -> void:
	if was_capture:
		non_capture_move_count = 0
		return
	non_capture_move_count += 1
	if non_capture_move_count == NON_CAPTURE_THRESHOLD:
		condition_met_count += 1

func can_offer_draw() -> bool:
	return non_capture_move_count >= NON_CAPTURE_THRESHOLD and not should_force_draw()

func on_reject() -> void:
	non_capture_move_count = 0

func should_force_draw() -> bool:
	return condition_met_count >= FORCE_DRAW_AFTER_OFFERS

func accept_draw() -> bool:
	return can_offer_draw() or should_force_draw()

func export_state() -> Dictionary:
	return {
		"non_capture_move_count": non_capture_move_count,
		"condition_met_count": condition_met_count,
	}

func import_state(state: Dictionary) -> void:
	non_capture_move_count = int(state.get("non_capture_move_count", 0))
	condition_met_count = int(state.get("condition_met_count", 0))
