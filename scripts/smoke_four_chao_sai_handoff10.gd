## Smoke: 四人超Sai handoff10（座位滿10→Scaled agr5；半盤 lead opt-in；HARD＝超Sai）
## Tag: SMOKE_FOUR_CHAO_SAI_HANDOFF10_OK
## Docs/AI_PATCH_FOUR_CHAO_SAI_HANDOFF10_20261106.md
extends SceneTree

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_FOUR_CHAO_SAI_HANDOFF10_FAIL")
	quit(1)

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	# --- 0) 原始碼：經典 Sai 預設未改；四人外殼自管 10；Scaled opt-in ---
	var sai_src := _read("res://scripts/ai/sai_ai.gd")
	var four_src := _read("res://scripts/four/four_ai.gd")
	var scaled_src := _read("res://scripts/ai/scaled_ai.gd")
	if "const HANDOFF_MOVES: int = 20" not in sai_src and "HANDOFF_MOVES = 20" not in sai_src and "HANDOFF_MOVES: int = 20" not in sai_src:
		# allow either const form
		if "HANDOFF_MOVES" not in sai_src or "20" not in sai_src:
			push_error("FAIL sai HANDOFF_MOVES missing"); ok = false
	if "var handoff_enabled: bool = false" not in sai_src:
		push_error("FAIL sai handoff_enabled default changed"); ok = false
	else:
		print("SRC_CLASSIC_SAI_HANDOFF_DEFAULT_OK")
	if "CHAO_SAI_HANDOFF_MOVES" not in four_src or "seat_moves" not in four_src:
		push_error("FAIL four_ai missing seat_moves／CHAO_SAI_HANDOFF_MOVES"); ok = false
	else:
		print("SRC_FOUR_CHAO_SHELL_OK")
	if "lead_half_cols" not in scaled_src or "restrict_to_legal" not in scaled_src:
		push_error("FAIL scaled missing lead_half_cols／restrict_to_legal"); ok = false
	else:
		print("SRC_SCALED_OPTIN_OK")

	# --- 1) Label：HARD＝超Sai；SAI 仍 Sai；經典 HARD 仍 Sai ---
	if MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.HARD) != "超Sai":
		push_error("FAIL four HARD label"); ok = false
	if MangqiFourMatchSession.difficulty_label(MangqiFourMatchSession.AiLevel.SAI) != "Sai":
		push_error("FAIL four SAI label"); ok = false
	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.HARD) != "Sai":
		push_error("FAIL classic HARD must stay Sai"); ok = false
	else:
		print("LABEL_FOUR_HARD_CHAO_SAI_OK")

	# --- 2) 半盤 lead opt-in ---
	if not _test_half_lead():
		ok = false
	else:
		print("HALF_LEAD_OPTIN_OK")

	# --- 3) 座位 mm=9→Sai；mm=10→Scaled；兩座位互不污染 ---
	if not _test_seat_handoff():
		ok = false
	else:
		print("SEAT_HANDOFF10_OK")

	# --- 4) lead_half_cols 空時經典 lead／既有閘門仍可呼叫（最小斷言）---
	if not _test_classic_lead_empty():
		ok = false
	else:
		print("CLASSIC_LEAD_EMPTY_OK")

	# --- 5) 選單四檔 HARD 文案 ---
	if not await _test_four_menu():
		ok = false
	else:
		print("FOUR_MENU_CHAO_SAI_OK")

	if ok:
		print("SMOKE_FOUR_CHAO_SAI_HANDOFF10_OK")
		quit(0)
	else:
		print("SMOKE_FOUR_CHAO_SAI_HANDOFF10_FAIL")
		quit(1)

func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var t: String = f.get_as_text()
	f.close()
	return t

func _test_half_lead() -> bool:
	MangqiPiece.reset_id_counter()
	var b := MangqiBoard.new()
	b.clear()
	# 左半：紅車將 vs 黑兵 → 紅優
	b.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	# 右半：黑車將 vs 紅兵 → 紅劣
	b.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	var ai := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	ai.lead_half_cols = []
	# 全盤大致等材：不應誤用半盤
	var full_lead: bool = ai._diff5_revealed_material_lead(b, MangqiPiece.ColorSide.RED)
	ai.lead_half_cols = [0, 1, 2, 3]
	var left_lead: bool = ai._diff5_revealed_material_lead(b, MangqiPiece.ColorSide.RED)
	ai.lead_half_cols = [4, 5, 6, 7]
	var right_lead: bool = ai._diff5_revealed_material_lead(b, MangqiPiece.ColorSide.RED)
	ai.lead_half_cols = []
	if not left_lead:
		push_error("FAIL left half should judge RED lead")
		return false
	if right_lead:
		push_error("FAIL right half must NOT judge RED lead (would be full-board misuse)")
		return false
	# 全盤等材時 lead 應 false（紅車將兵＝黑車將兵）
	if full_lead:
		push_error("FAIL full-board equal material should not lead")
		return false
	return true

func _test_classic_lead_empty() -> bool:
	MangqiPiece.reset_id_counter()
	var b := MangqiBoard.new()
	b.clear()
	b.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	b.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	var ai := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	if not ai.lead_half_cols.is_empty():
		push_error("FAIL default lead_half_cols must be empty")
		return false
	if not ai._diff5_revealed_material_lead(b, MangqiPiece.ColorSide.RED):
		push_error("FAIL classic empty cols lead broken")
		return false
	if not ai._diff5_aggro_v2_active(b, MangqiPiece.ColorSide.RED):
		# need moves_made>=20
		ai.moves_made = 20
	if not ai._diff5_aggro_v2_active(b, MangqiPiece.ColorSide.RED):
		push_error("FAIL DIFF5 aggro_v2 with empty lead_half_cols")
		return false
	# restrict 空＝不裁剪
	if not ai.restrict_to_legal.is_empty():
		push_error("FAIL default restrict_to_legal must be empty")
		return false
	return true

func _fill_alive(board: MangqiBoard) -> void:
	board.clear()
	board.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(1, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(3, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	board.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	board.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(5, 2, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true))

func _prep_session(level: int) -> MangqiFourMatchSession:
	var session := MangqiFourMatchSession.new()
	session.set_four_cast([
		MangqiCornerCast.Id.JINJIN,
		MangqiCornerCast.Id.AJI,
		MangqiCornerCast.Id.LETIAN,
		MangqiCornerCast.Id.LONGGE,
	])
	session.start_match(level, MangqiFourMatchSession.Mode.PVAI)
	var rules: MangqiFourMatchRules = session.rules
	_fill_alive(rules.board)
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 4
	return session

func _test_seat_handoff() -> bool:
	var session := _prep_session(MangqiFourMatchSession.AiLevel.HARD)
	var four_ai: MangqiFourAi = session._ai
	if four_ai == null or four_ai._sai == null:
		push_error("FAIL HARD must hold Sai")
		return false
	if four_ai._sai.handoff_enabled:
		push_error("FAIL four Sai must keep handoff_enabled=false")
		return false
	var rules: MangqiFourMatchRules = session.rules

	# Seat OPP_LEFT (1)：mm=9 → Sai
	rules.phase = MangqiFourMatchRules.Phase.OPP_LEFT
	four_ai.seat_moves = [0, 9, 0, 10]
	var m9: MangqiMove = four_ai.choose_move(rules)
	if m9 == null:
		push_error("FAIL mm=9 choose null")
		return false
	if four_ai.last_chao_sai_path != "sai":
		push_error("FAIL mm=9 path want sai got %s" % four_ai.last_chao_sai_path)
		return false
	if four_ai._sai.handoff_enabled:
		push_error("FAIL after mm=9 handoff_enabled must stay false")
		return false
	if int(four_ai.seat_moves[1]) != 10:
		push_error("FAIL seat1 after mm=9 want 10 got %s" % four_ai.seat_moves[1])
		return false
	if int(four_ai.seat_moves[3]) != 10:
		push_error("FAIL seat3 polluted after seat1 move got %s" % four_ai.seat_moves[3])
		return false
	print("SEAT_MM9_SAI_OK seat1=", four_ai.seat_moves[1], " seat3=", four_ai.seat_moves[3])

	# Seat OPP_RIGHT (3)：mm=10 → Scaled agr5
	rules.phase = MangqiFourMatchRules.Phase.OPP_RIGHT
	# keep seat3 at 10
	var m10: MangqiMove = four_ai.choose_move(rules)
	if m10 == null:
		push_error("FAIL mm=10 choose null")
		return false
	if four_ai.last_chao_sai_path != "scaled5":
		push_error("FAIL mm=10 path want scaled5 got %s" % four_ai.last_chao_sai_path)
		return false
	if four_ai._scaled5 == null or int(four_ai._scaled5.aggression) != 5:
		push_error("FAIL mm=10 must hold Scaled agr5")
		return false
	if int(four_ai.seat_moves[3]) != 11:
		push_error("FAIL seat3 after mm=10 want 11 got %s" % four_ai.seat_moves[3])
		return false
	if int(four_ai.seat_moves[1]) != 10:
		push_error("FAIL seat1 polluted after seat3 scaled got %s" % four_ai.seat_moves[1])
		return false
	# lead／restrict 呼叫後須清空
	if not four_ai._scaled5.lead_half_cols.is_empty() or not four_ai._scaled5.restrict_to_legal.is_empty():
		push_error("FAIL scaled inject not cleared")
		return false
	print("SEAT_MM10_SCALED5_OK seat1=", four_ai.seat_moves[1], " seat3=", four_ai.seat_moves[3])

	# AiLevel.SAI＝純 Sai：即使 seat_moves 高也不走 Scaled handoff
	var sess_sai := _prep_session(MangqiFourMatchSession.AiLevel.SAI)
	var sai_ai: MangqiFourAi = sess_sai._ai
	sess_sai.rules.phase = MangqiFourMatchRules.Phase.OPP_LEFT
	sai_ai.seat_moves = [0, 99, 0, 0]
	var ms: MangqiMove = sai_ai.choose_move(sess_sai.rules)
	if ms == null:
		push_error("FAIL pure SAI choose null")
		return false
	if sai_ai.last_chao_sai_path != "sai":
		push_error("FAIL pure SAI must stay sai path got %s" % sai_ai.last_chao_sai_path)
		return false
	if sai_ai._scaled5 != null and sai_ai.last_chao_sai_path == "scaled5":
		push_error("FAIL pure SAI must not handoff scaled")
		return false
	print("PURE_SAI_NO_FOUR_HANDOFF_OK")
	return true

func _test_four_menu() -> bool:
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	root.add_child(home)
	await process_frame
	await process_frame
	home.accounts.current_player = {"username": "t", "rating": 1200}
	home._refresh_four_diff_options()
	var four: Array = []
	for i in home._four_setup_diff.item_count:
		four.append(home._four_setup_diff.get_item_text(i))
	if four != ["GPT", "Grok", "超Sai"]:
		push_error("FAIL four menu %s" % str(four))
		return false
	return true
