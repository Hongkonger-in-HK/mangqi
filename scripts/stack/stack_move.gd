## One stack-chess action: flip / descend(walk) / capture / step(踏) / vertical capture.
class_name MangqiStackMove
extends RefCounted

enum Kind { FLIP, DESCEND, CAPTURE, STEP, VCAPTURE }

var kind: Kind = Kind.FLIP
var from_x: int = 0
var from_y: int = 0
var to_x: int = 0
var to_y: int = 0

func _init(p_kind: Kind = Kind.FLIP, fx: int = 0, fy: int = 0, tx: int = 0, ty: int = 0) -> void:
	kind = p_kind
	from_x = fx
	from_y = fy
	to_x = tx
	to_y = ty

func is_flip() -> bool:
	return kind == Kind.FLIP

func label() -> String:
	match kind:
		Kind.FLIP:
			return "翻"
		Kind.DESCEND:
			return "走／降"
		Kind.CAPTURE:
			return "吃"
		Kind.STEP:
			return "踏"
		Kind.VCAPTURE:
			return "垂直吃"
		_:
			return "?"
