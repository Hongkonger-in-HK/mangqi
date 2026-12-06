## 冚棋 piece — standard Xiangqi types; display 帥/將 (not Banqi 師).
class_name MangqiKamPiece
extends RefCounted

enum Type { GENERAL, CHARIOT, HORSE, CANNON, ADVISOR, ELEPHANT, SOLDIER }
enum ColorSide { RED, BLACK }

static var _next_id: int = 1

var id: int
var type: Type
var color: ColorSide
var is_revealed: bool = false
var is_on_board: bool = true
## Square this piece started on (for assumed-identity); -1 if N/A.
var start_x: int = -1
var start_y: int = -1

func _init(p_type: Type, p_color: ColorSide, p_revealed: bool = false) -> void:
	id = _next_id
	_next_id += 1
	type = p_type
	color = p_color
	is_revealed = p_revealed
	is_on_board = true

func display_name() -> String:
	match type:
		Type.GENERAL:
			return "帥" if color == ColorSide.RED else "將"
		Type.CHARIOT:
			return "車"
		Type.HORSE:
			return "馬"
		Type.CANNON:
			return "炮"
		Type.ADVISOR:
			return "仕" if color == ColorSide.RED else "士"
		Type.ELEPHANT:
			return "相" if color == ColorSide.RED else "象"
		Type.SOLDIER:
			return "兵" if color == ColorSide.RED else "卒"
		_:
			return "?"

func anonymous_label() -> String:
	return "暗"

static func reset_id_counter() -> void:
	_next_id = 1

static func type_value(t: Type) -> int:
	match t:
		Type.GENERAL: return 10000
		Type.CHARIOT: return 900
		Type.CANNON: return 450
		Type.HORSE: return 400
		Type.ADVISOR: return 200
		Type.ELEPHANT: return 200
		Type.SOLDIER: return 100
		_: return 0
