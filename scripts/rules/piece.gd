## Piece types & colors — mirrored from Unity Mangqi.Rules (LOCKED SPEC).
## Rank high→low: 將＞車＞馬＞炮＞士＞象＞卒
## Display-only convention: red General is 帥; black General is 將.
## Red advisor/elephant display 仕／相; black 士／象. Red soldier 兵; black 卒.
class_name MangqiPiece
extends RefCounted

enum Type { GENERAL, CHARIOT, HORSE, CANNON, ADVISOR, ELEPHANT, SOLDIER }
enum ColorSide { RED, BLACK }

const TYPE_NAMES := {
	Type.GENERAL: "將",
	Type.CHARIOT: "車",
	Type.HORSE: "馬",
	Type.CANNON: "炮",
	Type.ADVISOR: "士",
	Type.ELEPHANT: "象",
	Type.SOLDIER: "卒",
}

static var _next_id: int = 1

var id: int
var type: Type
var color: ColorSide
var is_revealed: bool = false
var is_on_board: bool = true

func _init(p_type: Type, p_color: ColorSide, p_revealed: bool = false) -> void:
	id = _next_id
	_next_id += 1
	type = p_type
	color = p_color
	is_revealed = p_revealed
	is_on_board = true

func display_name() -> String:
	# Display only; type/rank semantics remain GENERAL / 將 / SOLDIER.
	if type == Type.GENERAL and color == ColorSide.RED:
		return "帥"
	if type == Type.ADVISOR and color == ColorSide.RED:
		return "仕"
	if type == Type.ELEPHANT and color == ColorSide.RED:
		return "相"
	# Display-only: red soldier is 兵; black remains 卒 (rank unchanged).
	if type == Type.SOLDIER and color == ColorSide.RED:
		return "兵"
	return TYPE_NAMES.get(type, "?")

static func reset_id_counter() -> void:
	_next_id = 1
