## Smoke: SAI_REWRITE_V2 九條。SMOKE_SAI_REWRITE_V2_OK
## Docs/AI_PATCH_SAI_REWRITE_V2_20261104.md
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	# 0) 預設 handoff_enabled=false；HANDOFF_MOVES=20
	var sai0 := MangqiSaiAi.new(RandomNumberGenerator.new())
	if sai0.handoff_enabled:
		push_error("FAIL default handoff_enabled want false"); ok = false
	elif int(MangqiSaiAi.HANDOFF_MOVES) != 20:
		push_error("FAIL HANDOFF_MOVES want 20"); ok = false
	elif sai0.handoff_target != "diff5":
		push_error("FAIL handoff_target want diff5"); ok = false
	else:
		print("V2_DEFAULT_HANDOFF_FALSE_OK")

	if MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.HARD) != "Sai":
		push_error("FAIL HARD label"); ok = false
	elif MangqiEloCalculator.get_ai_virtual_rating(MangqiMatchSession.AiLevel.HARD) != MangqiEloCalculator.AI_HARD_RATING:
		push_error("FAIL HARD Elo"); ok = false
	else:
		print("V2_MENU_SAI_ELO_OK")

	# --- (2) 第1手翻己暗車 ---
	MangqiPiece.reset_id_counter()
	var b2 := MangqiBoard.new()
	b2.clear()
	b2.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	b2.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	b2.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, false))
	b2.set_piece(4, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, false))
	b2.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, false))
	b2.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	var sai2 := MangqiSaiAi.new(RandomNumberGenerator.new())
	var m2: MangqiMove = sai2.choose_move(b2, MangqiPiece.ColorSide.RED)
	if m2 == null or not m2.is_flip or m2.from_x != 0 or m2.from_y != 0:
		push_error("FAIL (2) ply1 flip own chariot (0,0) got %s" % str(m2)); ok = false
	else:
		print("V2_R2_PLY1_OWN_CHARIOT_OK")

	# --- (3) 將旁暗卒翻＋下一手吃將 ---
	MangqiPiece.reset_id_counter()
	var b3 := MangqiBoard.new()
	b3.clear()
	b3.set_piece(4, 2, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b3.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	b3.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b3.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	var sai3 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai3.moves_made = 2
	var m3: MangqiMove = sai3.choose_move(b3, MangqiPiece.ColorSide.RED)
	if m3 == null or not m3.is_flip or m3.from_x != 4 or m3.from_y != 1:
		push_error("FAIL (3) flip dark soldier beside gen got %s" % str(m3)); ok = false
	else:
		print("V2_R3_FLIP_SOLDIER_OK")
		b3.get_piece(4, 1).is_revealed = true
		var m3b: MangqiMove = sai3.choose_move(b3, MangqiPiece.ColorSide.RED)
		if m3b == null or m3b.is_flip or not (m3b.to_x == 4 and m3b.to_y == 2):
			push_error("FAIL (3) chain eat gen got %s" % str(m3b)); ok = false
		else:
			print("V2_R3_CHAIN_EAT_GEN_OK")

	# --- (3b) 暗將旁：翻卒後下一手翻敵將（明兵安全）---
	MangqiPiece.reset_id_counter()
	var b3d := MangqiBoard.new()
	b3d.clear()
	b3d.set_piece(4, 2, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, false))  # 暗將
	b3d.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	b3d.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b3d.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	var sai3d := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai3d.moves_made = 2
	var m3d: MangqiMove = sai3d.choose_move(b3d, MangqiPiece.ColorSide.RED)
	if m3d == null or not m3d.is_flip or m3d.from_x != 4 or m3d.from_y != 1:
		push_error("FAIL (3) flip soldier vs dark gen got %s" % str(m3d)); ok = false
	else:
		b3d.get_piece(4, 1).is_revealed = true
		var m3d2: MangqiMove = sai3d.choose_move(b3d, MangqiPiece.ColorSide.RED)
		if m3d2 == null or not m3d2.is_flip or m3d2.from_x != 4 or m3d2.from_y != 2:
			push_error("FAIL (3) chain flip dark gen got %s" % str(m3d2)); ok = false
		else:
			print("V2_R3_CHAIN_FLIP_DARK_GEN_OK")

	# --- (4) 敵明車旁翻己暗將＋追吃 ---
	MangqiPiece.reset_id_counter()
	var b4 := MangqiBoard.new()
	b4.clear()
	b4.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b4.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, false))  # 暗將旁車
	b4.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	b4.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	var sai4 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai4.moves_made = 2
	var m4: MangqiMove = sai4.choose_move(b4, MangqiPiece.ColorSide.RED)
	if m4 == null or not m4.is_flip or m4.from_x != 2 or m4.from_y != 1:
		push_error("FAIL (4) flip own dark gen beside chu got %s" % str(m4)); ok = false
	else:
		print("V2_R4_FLIP_OWN_GEN_OK")
		b4.get_piece(2, 1).is_revealed = true
		var m4b: MangqiMove = sai4.choose_move(b4, MangqiPiece.ColorSide.RED)
		# 將吃車（若安全）或追
		if m4b == null:
			push_error("FAIL (4) chain null"); ok = false
		elif m4b.is_flip:
			push_error("FAIL (4) chain should move/eat got flip %s" % str(m4b)); ok = false
		elif m4b.from_x == 2 and m4b.from_y == 1 and m4b.to_x == 3 and m4b.to_y == 1:
			print("V2_R4_CHAIN_EAT_CHU_OK")
		else:
			# 可能因安全追其他格；仍須動將
			if m4b.from_x == 2 and m4b.from_y == 1:
				print("V2_R4_CHAIN_CHASE_OK")
			else:
				push_error("FAIL (4) chain actor not gen got %s" % str(m4b)); ok = false

	# --- (5) 己明將旁翻敵暗車＋追吃 ---
	MangqiPiece.reset_id_counter()
	var b5 := MangqiBoard.new()
	b5.clear()
	b5.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b5.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, false))  # 敵暗車
	b5.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	b5.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	var sai5 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai5.moves_made = 2
	var m5: MangqiMove = sai5.choose_move(b5, MangqiPiece.ColorSide.RED)
	if m5 == null or not m5.is_flip or m5.from_x != 3 or m5.from_y != 1:
		push_error("FAIL (5) flip enemy dark chu got %s" % str(m5)); ok = false
	else:
		print("V2_R5_FLIP_ENEMY_CHU_OK")
		b5.get_piece(3, 1).is_revealed = true
		var m5b: MangqiMove = sai5.choose_move(b5, MangqiPiece.ColorSide.RED)
		if m5b == null or m5b.is_flip or not (m5b.from_x == 2 and m5b.from_y == 1 and m5b.to_x == 3 and m5b.to_y == 1):
			# 將吃車；若 gives_free 則可能追——此盤無保護應吃
			push_error("FAIL (5) chain eat chu got %s" % str(m5b)); ok = false
		else:
			print("V2_R5_CHAIN_EAT_CHU_OK")

	# --- (6) 鄰吃／車旁翻馬以下／隨機安全暗 ---
	MangqiPiece.reset_id_counter()
	var b6a := MangqiBoard.new()
	b6a.clear()
	b6a.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b6a.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, true))
	b6a.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, false))
	b6a.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, false))
	var sai6a := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai6a.moves_made = 1
	var m6a: MangqiMove = sai6a.choose_move(b6a, MangqiPiece.ColorSide.RED)
	if m6a == null or m6a.is_flip or not (m6a.to_x == 3 and m6a.to_y == 1):
		push_error("FAIL (6) adj capture got %s" % str(m6a)); ok = false
	else:
		print("V2_R6_ADJ_CAPTURE_OK")

	MangqiPiece.reset_id_counter()
	var b6f := MangqiBoard.new()
	b6f.clear()
	b6f.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b6f.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, false))
	b6f.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	b6f.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, false))
	b6f.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, false))
	var sai6f := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai6f.moves_made = 2
	var m6f: MangqiMove = sai6f.choose_move(b6f, MangqiPiece.ColorSide.RED)
	if m6f == null or not m6f.is_flip or m6f.from_x != 3 or m6f.from_y != 1:
		push_error("FAIL (6) flip horse beside chu got %s" % str(m6f)); ok = false
	else:
		print("V2_R6_FLIP_HORSE_BESIDE_CHU_OK")

	MangqiPiece.reset_id_counter()
	var b6r := MangqiBoard.new()
	b6r.clear()
	b6r.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	b6r.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, false))
	b6r.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, false))
	b6r.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, false))
	var sai6r := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai6r.moves_made = 2
	var m6r: MangqiMove = sai6r.choose_move(b6r, MangqiPiece.ColorSide.RED)
	if m6r == null or not m6r.is_flip:
		push_error("FAIL (6) random safe own dark got %s" % str(m6r)); ok = false
	else:
		var pr = b6r.get_piece(m6r.from_x, m6r.from_y)
		if pr == null or pr.color != MangqiPiece.ColorSide.RED:
			push_error("FAIL (6) random flip not own got %s" % str(m6r)); ok = false
		else:
			print("V2_R6_RANDOM_OWN_DARK_OK")

	# --- (7) 無保護吃／有保護不吃／逃 ---
	MangqiPiece.reset_id_counter()
	var b7a := MangqiBoard.new()
	b7a.clear()
	b7a.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b7a.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	b7a.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b7a.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	var sai7a := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai7a.moves_made = 5
	var m7a: MangqiMove = sai7a.choose_move(b7a, MangqiPiece.ColorSide.RED)
	if m7a == null or m7a.is_flip or not (m7a.to_x == 3 and m7a.to_y == 1):
		push_error("FAIL (7) unprotected eat got %s" % str(m7a)); ok = false
	else:
		print("V2_R7_UNPROTECTED_EAT_OK")

	MangqiPiece.reset_id_counter()
	var b7b := MangqiBoard.new()
	b7b.clear()
	b7b.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b7b.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	b7b.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b7b.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b7b.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b7b.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	var sai7b := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai7b.moves_made = 5
	var m7b: MangqiMove = sai7b.choose_move(b7b, MangqiPiece.ColorSide.RED)
	if m7b != null and not m7b.is_flip and m7b.from_x == 2 and m7b.from_y == 1 and m7b.to_x == 3 and m7b.to_y == 1:
		push_error("FAIL (7) protected must NOT eat advisor got %s" % str(m7b)); ok = false
	else:
		print("V2_R7_PROTECTED_NO_EAT_OK")

	MangqiPiece.reset_id_counter()
	var b7c := MangqiBoard.new()
	b7c.clear()
	b7c.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	b7c.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b7c.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b7c.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b7c.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	var sai7c := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai7c.moves_made = 5
	var m7c: MangqiMove = sai7c.choose_move(b7c, MangqiPiece.ColorSide.RED)
	if m7c == null or m7c.is_flip or m7c.from_x != 2 or m7c.from_y != 1:
		push_error("FAIL (7) escape horse got %s" % str(m7c)); ok = false
	else:
		print("V2_R7_ESCAPE_OK")

	# --- (8) 兩步內獵殺一條路徑（鄰接無逃安全吃）---
	MangqiPiece.reset_id_counter()
	var b8 := MangqiBoard.new()
	b8.clear()
	# 紅車旁黑士，黑士四面堵住無逃
	b8.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b8.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, true))
	# 堵逃：上下左右除車外放己子／邊界。士在(3,1)；逃向(3,0)(3,2)(4,1)
	b8.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	b8.set_piece(3, 2, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.RED, true))
	b8.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	b8.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b8.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	var sai8 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai8.moves_made = 6
	var m8: MangqiMove = sai8.choose_move(b8, MangqiPiece.ColorSide.RED)
	# (7) 也會無保護吃；兩者皆可。至少要吃士
	if m8 == null or m8.is_flip or not (m8.to_x == 3 and m8.to_y == 1):
		push_error("FAIL (8) hunt/capture trapped advisor got %s" % str(m8)); ok = false
	else:
		print("V2_R8_HUNT_PATH_OK")

	# --- (9) ≥21 傾向吃子；handoff 預設 false ---
	MangqiPiece.reset_id_counter()
	var b9 := MangqiBoard.new()
	b9.clear()
	b9.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b9.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, true))
	b9.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b9.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	var sai9 := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai9.moves_made = 20
	var m9: MangqiMove = sai9.choose_move(b9, MangqiPiece.ColorSide.RED)
	if m9 == null or sai9.last_handoff_diff5:
		push_error("FAIL (9) must stay Sai rule9 got %s handoff=%s" % [str(m9), sai9.last_handoff_diff5]); ok = false
	elif m9.is_flip or not (m9.to_x == 3 and m9.to_y == 1):
		push_error("FAIL (9) prefer capture cannon got %s" % str(m9)); ok = false
	else:
		print("V2_R9_CAPTURE_OK")

	# --- (9) 禁長捉 ---
	MangqiPiece.reset_id_counter()
	var b9c := MangqiBoard.new()
	b9c.clear()
	b9c.set_piece(1, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b9c.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	b9c.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b9c.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b9c.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))
	var chase := MangqiChaseDelay.new()
	chase.current_pursuit_side = int(MangqiPiece.ColorSide.RED)
	chase.current_pursuit_target_id = b9c.get_piece(3, 1).id
	chase.current_pursuit_chaser_id = b9c.get_piece(1, 1).id
	chase.pursuit_streak = 14
	chase.warning_count = 2
	var sai9c := MangqiSaiAi.new(RandomNumberGenerator.new())
	sai9c.moves_made = 21
	sai9c.chase_ref = chase
	var m9c: MangqiMove = sai9c.choose_move(b9c, MangqiPiece.ColorSide.RED, chase)
	if m9c != null and not m9c.is_flip and not m9c.is_capture:
		if m9c.from_x == 1 and m9c.from_y == 1:
			var stick := false
			var dx := [1, -1, 0, 0]
			var dy := [0, 0, 1, -1]
			for d in 4:
				if m9c.to_x + dx[d] == 3 and m9c.to_y + dy[d] == 1:
					stick = true
			if stick:
				push_error("FAIL (9) must not extend quiet chase got %s" % str(m9c)); ok = false
			else:
				print("V2_R9_NO_LONG_CHASE_OK")
		else:
			print("V2_R9_NO_LONG_CHASE_OK")
	else:
		print("V2_R9_NO_LONG_CHASE_OK")

	# chao_sai 開關：enabled=true @20 → DIFF5
	var shb := MangqiBoard.new()
	shb.clear()
	shb.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	shb.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	shb.set_piece(3, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, false))
	shb.set_piece(4, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, false))
	shb.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, false))
	shb.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	shb.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, false))
	var chao := MangqiSaiAi.new(RandomNumberGenerator.new())
	chao.handoff_enabled = true
	chao.moves_made = 20
	var mch: MangqiMove = chao.choose_move(shb, MangqiPiece.ColorSide.RED)
	if mch == null or not chao.last_handoff_diff5:
		push_error("FAIL chao_sai switch @20"); ok = false
	else:
		print("V2_CHAO_SAI_SWITCH_OK")

	var _bc := MangqiBoard.new()
	_bc.clear()
	var _sq: bool = MangqiSaiAi.is_squeeze_2v1_outrank(_bc, MangqiPiece.ColorSide.RED)
	var _hang: Array = MangqiSaiAi.filter_immediate_hang_moves(_bc, MangqiPiece.ColorSide.RED, [])
	print("V2_COMPAT_STATICS_OK")

	if ok:
		print("SMOKE_SAI_REWRITE_V2_OK")
		quit(0)
	else:
		print("SMOKE_SAI_REWRITE_V2_FAIL")
		quit(1)
