extends SceneTree
func _init():
	call_deferred("r")
func r():
	var rules := MangqiKamRules.new()
	rules.board.clear()
	MangqiKamPiece.reset_id_counter()
	# Black king only at (4,0); Red chariot at (4,2) protected? simpler: chariot checkmate
	# Classic: red chariot on bottom of king file with king supporting — use two chariots
	rules.board.set_piece(4, 0, MangqiKamPiece.new(MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true))
	rules.board.set_piece(5, 9, MangqiKamPiece.new(MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true))
	# Red chariot at (0,0) checking along rank; red chariot at (4,2) — actually
	# Mate: black king (4,0), red chariot (4,8) checking on file, another chariot (0,0) covering escape... 
	# Simpler path: put black king with no moves and in check.
	# King at (3,0) palace, red chariot at (3,5) checks on file, red chariot at (0,0) covers rank escapes, advisors not present.
	rules.board.clear()
	MangqiKamPiece.reset_id_counter()
	rules.board.set_piece(3, 0, MangqiKamPiece.new(MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true))
	rules.board.set_piece(5, 9, MangqiKamPiece.new(MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true))
	rules.board.set_piece(3, 5, MangqiKamPiece.new(MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true))
	rules.board.set_piece(0, 0, MangqiKamPiece.new(MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true))
	rules.board.set_piece(8, 1, MangqiKamPiece.new(MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true))
	# Also cover (3,1) and (4,0)/(2,0)
	rules.board.set_piece(3, 9, MangqiKamPiece.new(MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true))
	rules.side_to_move = MangqiKamPiece.ColorSide.BLACK
	print("in_check=", rules.is_in_check(MangqiKamPiece.ColorSide.BLACK))
	print("moves=", rules.get_legal_moves().size())
	# Force evaluate like after red move: manually set finished via empty moves while checked
	if rules.is_in_check(MangqiKamPiece.ColorSide.BLACK) and rules.get_legal_moves().is_empty():
		print("MATE_POSITION_OK")
	else:
		print("MATE_POSITION_NOT_YET moves=", rules.get_legal_moves().size())
		for m in rules.get_legal_moves():
			print(" ", (m as MangqiKamMove).label())
	# Resign path already tested
	# Long check force
	rules = MangqiKamRules.new()
	rules.board.clear()
	MangqiKamPiece.reset_id_counter()
	rules.board.set_piece(4, 0, MangqiKamPiece.new(MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.BLACK, true))
	rules.board.set_piece(3, 9, MangqiKamPiece.new(MangqiKamPiece.Type.GENERAL, MangqiKamPiece.ColorSide.RED, true))
	rules.board.set_piece(0, 0, MangqiKamPiece.new(MangqiKamPiece.Type.CHARIOT, MangqiKamPiece.ColorSide.RED, true))
	# black soldier to block some and give black a move
	rules.board.set_piece(5, 3, MangqiKamPiece.new(MangqiKamPiece.Type.SOLDIER, MangqiKamPiece.ColorSide.BLACK, true))
	rules.side_to_move = MangqiKamPiece.ColorSide.RED
	rules.consecutive_checks = 6
	rules.last_check_side = MangqiKamPiece.ColorSide.RED
	# Move that keeps check
	if rules.try_apply(MangqiKamMove.new(0, 0, 1, 0)):
		print("after check move outcome=", rules.outcome, " msg=", rules.last_message, " cnt=", rules.consecutive_checks)
	else:
		print("check move illegal")
	quit(0)
