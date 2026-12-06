## Smoke: 四角投能 catalog, select UI, real peek / undo / letian weight, session wiring.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_CORNER_CAST_FAIL")
	quit(1)

func _run() -> void:
	var cat: Array = MangqiCornerCast.catalog()
	if cat.size() != 4:
		_fail("catalog size=%d" % cat.size())
		return
	var names: Array = []
	for e in cat:
		names.append(str(e["name"]))
	for need in ["金金", "阿雞", "樂天", "阿隆哥"]:
		if need not in names:
			_fail("missing %s" % need)
			return

	if not _test_peek():
		return
	if not _test_undo():
		return
	if not _test_letian():
		return

	var h: Script = load("res://scripts/ui/home_ui.gd")
	var node: Control = h.new()
	get_root().add_child(node)
	await process_frame
	await process_frame
	if node._character_select_cards.size() != 4:
		_fail("corner cards=%d" % node._character_select_cards.size())
		return
	if node._bg_tex == null or node._bg_tex.texture == null:
		_fail("login bg missing")
		return
	node._select_character(MangqiCornerCast.Id.AJI)
	if node.selected_character_id != MangqiCornerCast.Id.AJI:
		_fail("select aji")
		return
	var tex_ok := true
	for card in node._character_select_cards:
		var found := false
		for c in card.get_children():
			if c is HBoxContainer:
				for ch in (c as HBoxContainer).get_children():
					if ch is TextureRect and (ch as TextureRect).texture != null:
						found = true
		if not found:
			tex_ok = false
	if not tex_ok:
		_fail("character portrait missing")
		return

	var sess := MangqiMatchSession.new()
	sess.set_character(MangqiCornerCast.Id.AJI)
	sess.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	if sess.selected_character_id != MangqiCornerCast.Id.AJI or sess.skills.peek_uses_left != 1:
		_fail("session skills reset")
		return
	var peek: Dictionary = sess.skills.try_peek_hidden_chariot(sess.rules.board)
	if not peek.get("ok", false) or sess.skills.peek_uses_left != 0:
		_fail("session peek")
		return
	var cell: Vector2i = peek["cell"]
	var marked: MangqiPiece = sess.rules.board.get_piece(cell.x, cell.y)
	if marked == null or marked.is_revealed or marked.type != MangqiPiece.Type.CHARIOT:
		_fail("session peek cell")
		return

	print("SMOKE_CORNER_CAST_OK catalog=4 peek+undo+letian+art")
	quit(0)

func _test_peek() -> bool:
	var rt := MangqiCornerCastRuntime.new()
	rt.reset_for_match(MangqiCornerCast.Id.AJI)
	var empty: Dictionary = rt.try_peek_hidden_chariot(null)
	if empty.get("ok", false) or rt.peek_uses_left != 1:
		_fail("peek null should not consume")
		return false
	var board := MangqiBoard.new()
	board.setup_initial(_rng(7))
	var peek: Dictionary = rt.try_peek_hidden_chariot(board)
	if not peek.get("ok", false) or rt.peek_uses_left != 0:
		_fail("peek real")
		return false
	var cell: Vector2i = peek["cell"]
	var p: MangqiPiece = board.get_piece(cell.x, cell.y)
	if p == null or p.is_revealed or p.type != MangqiPiece.Type.CHARIOT:
		_fail("peek not hidden chariot")
		return false
	var again: Dictionary = rt.try_peek_hidden_chariot(board)
	if again.get("ok", false):
		_fail("peek should exhaust")
		return false
	return true

func _test_undo() -> bool:
	var sess := MangqiMatchSession.new()
	sess.set_character(MangqiCornerCast.Id.LONGGE)
	sess.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	# First action is a flip — must not consume the undo.
	var flipped := false
	for y in MangqiBoard.HEIGHT:
		if flipped:
			break
		for x in MangqiBoard.WIDTH:
			var mv := MangqiMove.new(x, y, x, y, true, false)
			if sess.try_player_move(mv):
				flipped = true
				break
	if not flipped:
		_fail("setup flip")
		return false
	var denied: Dictionary = sess.skills.try_undo_one_ply(sess)
	if denied.get("ok", false) or sess.skills.undo_uses_left != 1:
		_fail("undo flip should refuse: %s" % str(denied))
		return false
	if "翻" not in str(denied.get("reason", "")):
		_fail("undo flip reason %s" % str(denied))
		return false

	# Craft a capture the owner can take back, then an opponent reply.
	sess = MangqiMatchSession.new()
	sess.set_character(MangqiCornerCast.Id.LONGGE)
	sess.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	var board: MangqiBoard = sess.rules.board
	board.clear()
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	sess.rules.colors_assigned = true
	sess.rules.first_mover_color = MangqiPiece.ColorSide.RED
	sess.rules.side_to_move = MangqiPiece.ColorSide.RED
	sess.rules.plies_played = 4
	sess.human_color = MangqiPiece.ColorSide.RED
	sess.ai_color = MangqiPiece.ColorSide.BLACK
	var cap := MangqiMove.new(0, 0, 1, 0, false, true)
	if not sess.try_player_move(cap):
		_fail("capture setup")
		return false
	if sess.rules.board.get_piece(1, 0) == null or sess.rules.board.get_piece(1, 0).type != MangqiPiece.Type.CHARIOT:
		_fail("capture did not land")
		return false
	if not sess.request_ai_move():
		_fail("ai reply")
		return false
	var horse_at := Vector2i(-1, -1)
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var hp: MangqiPiece = sess.rules.board.get_piece(x, y)
			if hp != null and hp.is_on_board and hp.type == MangqiPiece.Type.HORSE:
				horse_at = Vector2i(x, y)
	if horse_at == Vector2i(3, 1):
		_fail("ai did not move horse")
		return false
	var crossed: Dictionary = sess.skills.try_undo_one_ply(sess)
	if not crossed.get("ok", false) or sess.skills.undo_uses_left != 0:
		_fail("pair undo after opponent move: %s" % str(crossed))
		return false
	if int(crossed.get("plies", 0)) != 2:
		_fail("pair undo plies %s" % str(crossed))
		return false
	var back_c: MangqiPiece = sess.rules.board.get_piece(0, 0)
	var back_s: MangqiPiece = sess.rules.board.get_piece(1, 0)
	var back_h: MangqiPiece = sess.rules.board.get_piece(3, 1)
	if back_c == null or back_c.type != MangqiPiece.Type.CHARIOT or not back_c.is_on_board:
		_fail("pair undo did not restore own mover")
		return false
	if back_s == null or back_s.type != MangqiPiece.Type.SOLDIER or not back_s.is_on_board:
		_fail("pair undo did not restore own capture")
		return false
	if back_h == null or back_h.type != MangqiPiece.Type.HORSE or not back_h.is_on_board:
		_fail("pair undo did not restore opponent")
		return false
	if sess.skills.try_undo_one_ply(sess).get("ok", false):
		_fail("pair undo should be spent")
		return false
	print("UNDO_AFTER_OPP_MOVE_OK")

	# Fresh capture, undo before the opponent acts.
	sess = MangqiMatchSession.new()
	sess.set_character(MangqiCornerCast.Id.LONGGE)
	sess.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	board = sess.rules.board
	board.clear()
	var attacker := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var victim := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true)
	board.set_piece(0, 0, attacker)
	board.set_piece(1, 0, victim)
	board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	sess.rules.colors_assigned = true
	sess.rules.first_mover_color = MangqiPiece.ColorSide.RED
	sess.rules.side_to_move = MangqiPiece.ColorSide.RED
	sess.rules.plies_played = 4
	sess.human_color = MangqiPiece.ColorSide.RED
	sess.ai_color = MangqiPiece.ColorSide.BLACK
	if not sess.try_player_move(MangqiMove.new(0, 0, 1, 0, false, true)):
		_fail("undo capture play")
		return false
	var ok: Dictionary = sess.skills.try_undo_one_ply(sess)
	if not ok.get("ok", false) or sess.skills.undo_uses_left != 0:
		_fail("undo should succeed: %s" % str(ok))
		return false
	var back: MangqiPiece = sess.rules.board.get_piece(0, 0)
	var restored: MangqiPiece = sess.rules.board.get_piece(1, 0)
	if back == null or back.type != MangqiPiece.Type.CHARIOT or not back.is_on_board:
		_fail("undo did not restore mover")
		return false
	if restored == null or restored.type != MangqiPiece.Type.SOLDIER or not restored.is_on_board:
		_fail("undo did not restore capture")
		return false
	if int(sess.rules.side_to_move) != int(MangqiPiece.ColorSide.RED):
		_fail("undo side")
		return false
	var spent: Dictionary = sess.skills.try_undo_one_ply(sess)
	if spent.get("ok", false):
		_fail("undo should be spent")
		return false
	return true

func _test_letian() -> bool:
	var rt := MangqiCornerCastRuntime.new()
	rt.reset_for_match(MangqiCornerCast.Id.LETIAN)
	if absf(rt.flip_weight_bias_for_cell(null, 0, 0, null) - 1.0) > 0.001:
		_fail("letian null bias")
		return false
	var board := MangqiBoard.new()
	board.setup_initial(_rng(3))
	var gx := -1
	var gy := -1
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and p.type == MangqiPiece.Type.GENERAL and p.color == MangqiPiece.ColorSide.RED:
				p.is_revealed = true
				gx = x
				gy = y
	if gx < 0:
		_fail("no red general")
		return false
	var hx := -1
	var hy := -1
	var dirs := [[1, 0], [-1, 0], [0, 1], [0, -1]]
	for d in dirs:
		var nx: int = gx + int(d[0])
		var ny: int = gy + int(d[1])
		if board.is_in_bounds(nx, ny):
			hx = nx
			hy = ny
			break
	var here: MangqiPiece = board.get_piece(hx, hy)
	if here != null and here.color == MangqiPiece.ColorSide.BLACK and MangqiCornerCastRuntime.is_major_type(here.type):
		var swapped := false
		for x in MangqiBoard.WIDTH:
			if swapped:
				break
			for y in MangqiBoard.HEIGHT:
				if x == hx and y == hy:
					continue
				var q: MangqiPiece = board.get_piece(x, y)
				if q != null and not q.is_revealed and not MangqiCornerCastRuntime.is_major_type(q.type):
					board.set_piece(hx, hy, q)
					board.set_piece(x, y, here)
					swapped = true
					break
	var cx := -1
	var cy := -1
	for x in MangqiBoard.WIDTH:
		if cx >= 0:
			break
		for y in MangqiBoard.HEIGHT:
			if abs(x - gx) + abs(y - gy) == 1:
				continue
			var cand: MangqiPiece = board.get_piece(x, y)
			if cand != null and not cand.is_revealed:
				cx = x
				cy = y
				break
	if cx < 0:
		_fail("no cold cell")
		return false
	var cold: MangqiPiece = board.get_piece(cx, cy)
	var cold_id: int = cold.id
	if rt.apply_major_flip_bias(board, cx, cy, MangqiPiece.ColorSide.BLACK, _rng(1)):
		_fail("cold cell should not bias")
		return false
	if board.get_piece(cx, cy).id != cold_id:
		_fail("cold cell mutated")
		return false
	if absf(rt.flip_weight_bias_for_cell(board, hx, hy, MangqiPiece.ColorSide.BLACK) - 2.0) > 0.001:
		_fail("hot weight")
		return false
	var trials := 240
	var hits := 0
	for i in trials:
		var clone := board.clone()
		var rng := _rng(1000 + i)
		if not rt.apply_major_flip_bias(clone, hx, hy, MangqiPiece.ColorSide.BLACK, rng):
			_fail("hot bias did not run")
			return false
		var got: MangqiPiece = clone.get_piece(hx, hy)
		if got != null and got.color == MangqiPiece.ColorSide.BLACK and MangqiCornerCastRuntime.is_major_type(got.type):
			hits += 1
	# Natural rate of a friendly major on one hidden cell is about 5/31 ≈ 0.16.
	# 2.0× weight lands near 0.28. Require a clear lift over the unweighted rate.
	if hits < int(float(trials) * 0.22):
		_fail("letian hit rate too low %d/%d" % [hits, trials])
		return false
	return true

func _rng(seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return rng
