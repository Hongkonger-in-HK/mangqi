extends SceneTree
func _init() -> void:
	MangqiPiece.reset_id_counter()
	var b := MangqiBoard.new()
	b.clear()
	# From smoke ENDGAME_CAP — need exact pieces
	# Read by running same setup as smoke - copy from file content we saw partially
	# Looking at lines 1060-1075
	quit(0)
