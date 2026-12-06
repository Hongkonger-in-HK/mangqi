## Headless checks: opening all-dark, Chinese difficulty ids, AI capture priority, PvP distinct characters.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_LOCKED_FAIL")
	quit(1)

func _run() -> void:
	if not _test_opening():
		return
	if not _test_difficulty():
		return
	if not _test_ai_priority():
		return
	if not _test_pvp_characters():
		return
	if not await _test_setup_ui():
		return
	print("SMOKE_LOCKED_OK")
	quit(0)

func _test_opening() -> bool:
	for seed in [1, 2, 3, 7, 42, 99]:
		var rules := MangqiMatchRules.new()
		rules.start_new_match(_rng(seed))
		var n: int = rules.board.count_revealed()
		if n != 0 or rules.plies_played != 0 or rules.colors_assigned:
			_fail("opening revealed=%d plies=%d seed=%d" % [n, rules.plies_played, seed])
			return false
		for m in rules.get_legal_moves():
			if not m.is_flip:
				_fail("opening legal non-flip")
				return false
	var session := MangqiMatchSession.new()
	session.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	if session.rules.board.count_revealed() != 0:
		_fail("session opening revealed")
		return false
	print("OPENING_REVEALED=0")
	return true

func _test_difficulty() -> bool:
	var labels := [
		MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.EASY),
		MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.MID),
		MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.HARD),
		MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.HIDDEN),
	]
	if labels != ["GPT", "Grok", "Sai", "隱藏"]:
		_fail("labels %s" % str(labels))
		return false
	if not MangqiMatchSession.is_hidden_unlocked(1499) or not MangqiMatchSession.is_hidden_unlocked(0):
		_fail("hidden should be free-unlocked")
		return false
	var session := MangqiMatchSession.new()
	session.start_match(MangqiMatchSession.AiLevel.HIDDEN, MangqiMatchSession.Mode.PVAI)
	if session.ai_level_label() != "隱藏":
		_fail("session label %s" % session.ai_level_label())
		return false
	print("DIFF_LABELS_OK")
	return true

func _test_ai_priority() -> bool:
	var levels: Array = [
		MangqiEasyAi.new(_rng(1)),
		MangqiMidAi.new(_rng(1)),
		MangqiHardAi.new(_rng(1)),
		MangqiHiddenAi.new(_rng(1)),
	]
	var pawn_board := _pawn_beats_other_board()
	var same_board := _same_rank_board()
	for ai in levels:
		for i in 6:
			var rng := _rng(4000 + i * 17)
			var inst = _fresh_ai(ai, rng)
			var m: MangqiMove = inst.choose_move(pawn_board, MangqiPiece.ColorSide.RED)
			if m == null or m.is_flip or m.from_x != 1 or m.from_y != 1 or m.to_x != 2 or m.to_y != 1:
				_fail("pawn-general not chosen by %s got %s" % [inst.get_class(), _fmt(m)])
				return false
			var m2: MangqiMove = inst.choose_move(same_board, MangqiPiece.ColorSide.RED)
			if m2 == null or m2.is_flip or m2.from_x != 1 or m2.from_y != 1 or m2.to_x != 2 or m2.to_y != 1:
				_fail("same-rank not chosen by %s got %s" % [inst.get_class(), _fmt(m2)])
				return false
	print("AI_PRIORITY_OK")
	return true

func _fresh_ai(sample, rng: RandomNumberGenerator):
	if sample is MangqiEasyAi:
		return MangqiEasyAi.new(rng)
	if sample is MangqiMidAi:
		return MangqiMidAi.new(rng)
	if sample is MangqiHardAi:
		return MangqiHardAi.new(rng)
	return MangqiHiddenAi.new(rng)

func _pawn_beats_other_board() -> MangqiBoard:
	# Own 卒 can capture enemy 將, and a chariot can capture a horse (different rank) plus a quiet step.
	var board := MangqiBoard.new()
	board.clear()
	board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	board.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(6, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	return board

func _same_rank_board() -> MangqiBoard:
	var board := MangqiBoard.new()
	board.clear()
	board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	board.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(5, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	return board

func _test_pvp_characters() -> bool:
	if MangqiMatchSession.pvp_seats_have_distinct_characters(MangqiCornerCast.Id.JINJIN, MangqiCornerCast.Id.JINJIN):
		_fail("same character accepted")
		return false
	if not MangqiMatchSession.pvp_seats_have_distinct_characters(MangqiCornerCast.Id.JINJIN, MangqiCornerCast.Id.AJI):
		_fail("distinct rejected")
		return false
	var sess := MangqiMatchSession.new()
	sess.set_character(MangqiCornerCast.Id.JINJIN)
	sess.set_character_b(MangqiCornerCast.Id.JINJIN)
	if sess.selected_character_b_id != -1 or sess.skills_b != null:
		_fail("duplicate B stored")
		return false
	sess.set_character(MangqiCornerCast.Id.AJI)
	sess.set_character_b(MangqiCornerCast.Id.LETIAN)
	sess.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVP)
	if sess.skills.character_id != MangqiCornerCast.Id.AJI:
		_fail("A skill")
		return false
	if sess.skills_b == null or sess.skills_b.character_id != MangqiCornerCast.Id.LETIAN:
		_fail("B skill")
		return false
	# B (black, second seat) flips beside an enemy revealed general: only B's 樂天 weights it.
	var board: MangqiBoard = sess.rules.board
	board.clear()
	board.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	board.set_piece(2, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false))
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	sess.rules.colors_assigned = true
	sess.rules.first_mover_color = MangqiPiece.ColorSide.RED
	sess.rules.side_to_move = MangqiPiece.ColorSide.BLACK
	sess.rules.plies_played = 2
	if not sess.try_player_move(MangqiMove.new(2, 2, 2, 2, true, false)):
		_fail("B flip")
		return false
	if not sess.skills_b.last_flip_weighted:
		_fail("B letian did not apply")
		return false
	if sess.skills.last_flip_weighted:
		_fail("A skill leaked onto B flip")
		return false
	# B 阿隆哥 undoes B's capture; A's 回棋 cannot take that ply.
	sess = MangqiMatchSession.new()
	sess.set_character(MangqiCornerCast.Id.LONGGE)
	sess.set_character_b(MangqiCornerCast.Id.JINJIN)
	sess.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVP)
	board = sess.rules.board
	board.clear()
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	sess.rules.colors_assigned = true
	sess.rules.first_mover_color = MangqiPiece.ColorSide.RED
	sess.rules.side_to_move = MangqiPiece.ColorSide.BLACK
	sess.rules.plies_played = 3
	if not sess.try_player_move(MangqiMove.new(0, 0, 1, 0, false, true)):
		_fail("B capture")
		return false
	if sess.undo_runtime_available() != null:
		_fail("A undo window opened for B's move")
		return false
	var denied: Dictionary = sess.skills.try_undo_one_ply(sess)
	if denied.get("ok", false):
		_fail("A undo stole B move")
		return false
	sess = MangqiMatchSession.new()
	sess.set_character(MangqiCornerCast.Id.JINJIN)
	sess.set_character_b(MangqiCornerCast.Id.LONGGE)
	sess.start_match(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVP)
	board = sess.rules.board
	board.clear()
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	sess.rules.colors_assigned = true
	sess.rules.first_mover_color = MangqiPiece.ColorSide.RED
	sess.rules.side_to_move = MangqiPiece.ColorSide.BLACK
	sess.rules.plies_played = 3
	if not sess.try_player_move(MangqiMove.new(0, 0, 1, 0, false, true)):
		_fail("B longge capture")
		return false
	var rt: MangqiCornerCastRuntime = sess.undo_runtime_available()
	if rt == null or rt != sess.skills_b:
		_fail("B undo window missing")
		return false
	var undone: Dictionary = rt.try_undo_one_ply(sess)
	if not undone.get("ok", false):
		_fail("B undo failed %s" % str(undone))
		return false
	var back: MangqiPiece = sess.rules.board.get_piece(0, 0)
	if back == null or back.type != MangqiPiece.Type.CHARIOT:
		_fail("B undo restore")
		return false
	print("PVP_CHARACTERS_OK")
	return true

func _test_setup_ui() -> bool:
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(home)
	await process_frame
	await process_frame
	home.selected_character_id = MangqiCornerCast.Id.JINJIN
	home._set_setup_mode(1)
	if home._setup_start_btn == null or not home._setup_start_btn.disabled:
		_fail("start should block before B picks")
		return false
	home._select_b_character(MangqiCornerCast.Id.JINJIN)
	if home.selected_character_b_id != -1 or not home._setup_start_btn.disabled:
		_fail("same as A should stay blocked")
		return false
	var saw_taken := false
	for c in home._setup_b_char_row.get_children():
		if c is Button and str((c as Button).text).find("已選") >= 0 and (c as Button).disabled:
			saw_taken = true
	if not saw_taken:
		_fail("A character not disabled")
		return false
	home._select_b_character(MangqiCornerCast.Id.LONGGE)
	if home.selected_character_b_id != MangqiCornerCast.Id.LONGGE or home._setup_start_btn.disabled:
		_fail("distinct B should enable start")
		return false
	home._set_setup_mode(0)
	if home._setup_start_btn.disabled:
		_fail("PvAI start should not wait for B")
		return false
	home.accounts.current_player = {"username": "shot", "rating": 1600}
	home._refresh_setup_diff_options()
	var got: Array = []
	for i in home._setup_diff.item_count:
		got.append(home._setup_diff.get_item_text(i))
		if home._setup_diff.get_item_id(i) != i:
			_fail("diff id drifted %d" % i)
			return false
	if got != ["GPT", "Grok", "Sai", "Gemini", "豆包", "隱藏"]:
		_fail("option texts %s" % str(got))
		return false
	if home._setup_hidden_hint == null:
		_fail("hidden hint node missing")
		return false
	# Unlock copy cleared — free Hidden.
	print("SETUP_UI_OK")
	return true

func _fmt(m: MangqiMove) -> String:
	if m == null:
		return "null"
	return "%d,%d->%d,%d flip=%s cap=%s" % [m.from_x, m.from_y, m.to_x, m.to_y, m.is_flip, m.is_capture]

func _rng(seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return rng
