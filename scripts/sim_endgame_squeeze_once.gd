extends SceneTree

## Short sim: Red chariot+2sold vs Black chariot (flee/safe Black).
func _init() -> void:
	# 1) Red to move adjacent → instant capture
	var b1 := MangqiBoard.new()
	b1.clear()
	b1.set_piece(5, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b1.set_piece(0, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var sai1 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai1.moves_made = 100
	var m1: MangqiMove = sai1.choose_move(b1, MangqiPiece.ColorSide.RED)
	if m1 == null or not (m1.from_x == 5 and m1.from_y == 2 and m1.to_x == 5 and m1.to_y == 1):
		print("SIM_ENDGAME_RED_FIRST_CAPTURE_FAIL %s" % str(m1))
		quit(1)
		return
	print("SIM_ENDGAME_RED_FIRST_CAPTURE_OK")

	# 2) Separated: push soldiers / press within 50 plies
	var b3 := MangqiBoard.new()
	b3.clear()
	b3.set_piece(4, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b3.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b3.set_piece(0, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	b3.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var sai3 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai3.moves_made = 100
	var sold0 := 7
	var won3 := false
	var best_sd := sold0
	var best_cd := 99
	for _i in 50:
		var mr: MangqiMove = sai3.choose_move(b3, MangqiPiece.ColorSide.RED)
		if mr == null:
			break
		if _i < 10:
			var mp: MangqiPiece = b3.get_piece(mr.from_x, mr.from_y)
			print(
				"RED_MOVE %d type=%s (%d,%d)->(%d,%d)"
				% [_i, str(mp.type) if mp else "?", mr.from_x, mr.from_y, mr.to_x, mr.to_y]
			)
		if not mr.is_flip:
			b3.apply_move(mr)
		if b3.count_pieces(MangqiPiece.ColorSide.BLACK) == 0:
			won3 = true
			print("SIM_ENDGAME_SEPARATED_RED_WIN ply=%d" % _i)
			break
		var mb: MangqiMove = _black_reply(b3)
		if mb != null and not mb.is_flip:
			b3.apply_move(mb)
		if b3.count_pieces(MangqiPiece.ColorSide.RED) == 0:
			print("SIM_ENDGAME_SEPARATED_BLACK_WIN")
			quit(1)
			return
		var bx := -1
		var by := -1
		for x in MangqiBoard.WIDTH:
			for y in MangqiBoard.HEIGHT:
				var p: MangqiPiece = b3.get_piece(x, y)
				if p != null and p.color == MangqiPiece.ColorSide.BLACK:
					bx = x
					by = y
		if bx < 0:
			continue
		var sd := 99
		var cd := 99
		for x2 in MangqiBoard.WIDTH:
			for y2 in MangqiBoard.HEIGHT:
				var r: MangqiPiece = b3.get_piece(x2, y2)
				if r == null or r.color != MangqiPiece.ColorSide.RED:
					continue
				var d: int = absi(x2 - bx) + absi(y2 - by)
				if r.type == MangqiPiece.Type.SOLDIER:
					sd = mini(sd, d)
				if r.type == MangqiPiece.Type.CHARIOT:
					cd = mini(cd, d)
		best_sd = mini(best_sd, sd)
		best_cd = mini(best_cd, cd)
	if won3:
		print("SIM_ENDGAME_SQUEEZE_OK")
		quit(0)
		return
	print("SIM_ENDGAME_SEPARATED_PRESS sold_d=%d chu_d=%d black=%d" % [best_sd, best_cd, b3.count_pieces(MangqiPiece.ColorSide.BLACK)])
	if best_sd < sold0 or best_cd <= 2:
		print("SIM_ENDGAME_SEPARATED_PRESS_OK")
		print("SIM_ENDGAME_SQUEEZE_OK")
		quit(0)
		return
	print("SIM_ENDGAME_SEPARATED_WEAK")
	quit(1)

func _black_reply(board: MangqiBoard) -> MangqiMove:
	var legal: Array = MangqiAiEval.legal_moves(board, MangqiPiece.ColorSide.BLACK)
	var best_cap: MangqiMove = null
	var best_g := -1
	for m in legal:
		if m == null or m.is_flip:
			continue
		var g: int = MangqiAiEval.capture_gain(board, m)
		if g <= 0:
			continue
		if MangqiAiEval.gives_free_capture(board, m, MangqiPiece.ColorSide.BLACK):
			continue
		if g > best_g:
			best_g = g
			best_cap = m
	if best_cap != null:
		return best_cap
	var best: MangqiMove = null
	var best_fd := -1
	for m2 in legal:
		if m2 == null or m2.is_flip:
			continue
		if board.get_piece(m2.to_x, m2.to_y) != null:
			continue
		var fd := 0
		for x in MangqiBoard.WIDTH:
			for y in MangqiBoard.HEIGHT:
				var rp: MangqiPiece = board.get_piece(x, y)
				if rp == null or rp.color != MangqiPiece.ColorSide.RED:
					continue
				fd += absi(m2.to_x - x) + absi(m2.to_y - y)
		if fd > best_fd:
			best_fd = fd
			best = m2
	return best
