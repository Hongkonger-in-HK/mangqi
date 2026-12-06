## 冚棋 move: from→to (capture implied if dest occupied).
class_name MangqiKamMove
extends RefCounted

var from_x: int = 0
var from_y: int = 0
var to_x: int = 0
var to_y: int = 0

func _init(fx: int = 0, fy: int = 0, tx: int = 0, ty: int = 0) -> void:
	from_x = fx
	from_y = fy
	to_x = tx
	to_y = ty

func label() -> String:
	return "(%d,%d)→(%d,%d)" % [from_x, from_y, to_x, to_y]
