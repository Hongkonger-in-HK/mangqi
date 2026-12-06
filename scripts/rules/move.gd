## One move: flip, move, or capture.
class_name MangqiMove
extends RefCounted

var from_x: int
var from_y: int
var to_x: int
var to_y: int
var is_flip: bool = false
var is_capture: bool = false

func _init(fx: int, fy: int, tx: int, ty: int, flip: bool = false, capture: bool = false) -> void:
	from_x = fx
	from_y = fy
	to_x = tx
	to_y = ty
	is_flip = flip
	is_capture = capture
