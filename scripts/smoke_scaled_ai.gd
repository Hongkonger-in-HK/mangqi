## Smoke: MangqiScaledAi 難度1–5 + classic 九檔選單. SMOKE_SCALED_AI_OK
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	# Labels + Elo placeholders (do not change GPT/Grok/Sai/Gemini ratings)
	var diff_levels: Array = [
		MangqiMatchSession.AiLevel.DIFF1,
		MangqiMatchSession.AiLevel.DIFF2,
		MangqiMatchSession.AiLevel.DIFF3,
		MangqiMatchSession.AiLevel.DIFF4,
		MangqiMatchSession.AiLevel.DIFF5,
	]
	for i in range(diff_levels.size()):
		var lab: String = MangqiMatchSession.difficulty_label(diff_levels[i])
		if lab != "難度%d" % (i + 1):
			push_error("FAIL label %s" % lab); ok = false
	if MangqiEloCalculator.get_ai_virtual_rating(MangqiMatchSession.AiLevel.DIFF1) != 1000:
		push_error("FAIL DIFF1 elo"); ok = false
	if MangqiEloCalculator.get_ai_virtual_rating(MangqiMatchSession.AiLevel.DIFF5) != 1550:
		push_error("FAIL DIFF5 elo"); ok = false
	if MangqiEloCalculator.AI_MID_RATING != 1600 or MangqiEloCalculator.AI_EASY_RATING != 1400:
		push_error("FAIL existing elo changed"); ok = false
	if MangqiEloCalculator.AI_HARD_RATING != 1100 or MangqiEloCalculator.AI_GEMINI_RATING != 1200:
		push_error("FAIL existing elo changed"); ok = false

	# start_match wires ScaledAi
	for agr in range(1, 6):
		var sess := MangqiMatchSession.new()
		sess.start_match(diff_levels[agr - 1], MangqiMatchSession.Mode.PVAI)
		var ai = sess.get("_ai")
		if ai == null or not (ai is MangqiScaledAi):
			push_error("FAIL DIFF%d not ScaledAi" % agr); ok = false
		elif int((ai as MangqiScaledAi).aggression) != agr:
			push_error("FAIL DIFF%d aggression=%s" % [agr, (ai as MangqiScaledAi).aggression]); ok = false

	# DIFF3 不委託 Mid（走 Scaled 權重路徑）
	var s3 := MangqiScaledAi.new(RandomNumberGenerator.new(), 3)
	MangqiPiece.reset_id_counter()
	var b0 := MangqiBoard.new()
	b0.clear()
	b0.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, false))
	b0.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b0.set_piece(2, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	var m3: MangqiMove = s3.choose_move(b0, MangqiPiece.ColorSide.RED)
	if m3 == null:
		push_error("FAIL DIFF3 choose null"); ok = false
	var fsrc := FileAccess.open("res://scripts/ai/scaled_ai.gd", FileAccess.READ)
	var src: String = fsrc.get_as_text()
	fsrc.close()
	if "MangqiMidAi.new" in src or "var _mid" in src:
		push_error("FAIL DIFF3 still has Mid hook"); ok = false
	else:
		print("SCALED_DIFF3_NO_MID_OK")

	# Board: safe big capture (車吃馬，落地不受攻) + many flips/quiet
	MangqiPiece.reset_id_counter()
	var board := MangqiBoard.new()
	board.clear()
	# Red chariot at 3,2 can eat black horse at 3,1; horse not defended
	board.set_piece(3, 2, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	board.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	board.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	board.set_piece(6, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))  # balance major_lead
	# darks for flips
	board.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	board.set_piece(1, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, false))
	board.set_piece(2, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	board.set_piece(4, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false))
	board.set_piece(5, 3, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, false))
	board.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, false))
	board.set_piece(7, 0, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.BLACK, false))
	# quiet: red general can step to 1,0 empty

	var eat_count5 := 0
	var quiet_or_flip1 := 0
	var trials := 40
	for t in trials:
		var rng5 := RandomNumberGenerator.new()
		rng5.seed = 5000 + t
		var a5 := MangqiScaledAi.new(rng5, 5)
		var mv5: MangqiMove = a5.choose_move(board, MangqiPiece.ColorSide.RED)
		if mv5 != null and not mv5.is_flip and mv5.from_x == 3 and mv5.from_y == 2 and mv5.to_x == 3 and mv5.to_y == 1:
			eat_count5 += 1
		var rng1 := RandomNumberGenerator.new()
		rng1.seed = 1000 + t
		var a1 := MangqiScaledAi.new(rng1, 1)
		var mv1: MangqiMove = a1.choose_move(board, MangqiPiece.ColorSide.RED)
		if mv1 != null and (mv1.is_flip or not (mv1.from_x == 3 and mv1.from_y == 2 and mv1.to_x == 3 and mv1.to_y == 1)):
			quiet_or_flip1 += 1
	# DIFF5 must mostly eat; DIFF1 often flip/quiet (miss + flip pref)
	if eat_count5 < int(trials * 0.7):
		push_error("FAIL DIFF5 should prefer big eat got %d/%d" % [eat_count5, trials]); ok = false
	else:
		print("SCALED_DIFF5_PREFERS_EAT_OK count=", eat_count5)
	if quiet_or_flip1 < int(trials * 0.15):
		push_error("FAIL DIFF1 should sometimes skip eat got quiet/flip=%d/%d" % [quiet_or_flip1, trials]); ok = false
	else:
		print("SCALED_DIFF1_ALLOWS_QUIET_OR_FLIP_OK count=", quiet_or_flip1)

	# 近等價／小虧（Scaled V2 權重）：紅馬吃黑炮，落地被黑馬反咬
	# net = 1800-2000 = -200；DIFF1/2 不應吃；DIFF5 應吃（min_net≥−卒動態）。
	MangqiPiece.reset_id_counter()
	var beq := MangqiBoard.new()
	beq.clear()
	beq.set_piece(3, 2, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.RED, true))
	beq.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.CANNON, MangqiPiece.ColorSide.BLACK, true))
	beq.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true))
	beq.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	beq.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	beq.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	beq.set_piece(1, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, false))
	beq.set_piece(2, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, false))
	beq.set_piece(5, 3, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, false))
	beq.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.BLACK, false))
	
	var legal_eq: Array = MangqiAiEval.legal_moves(beq, MangqiPiece.ColorSide.RED)
	var eq_move: MangqiMove = null
	for m in legal_eq:
		if m.is_flip:
			continue
		if m.from_x == 3 and m.from_y == 2 and m.to_x == 3 and m.to_y == 1:
			eq_move = m
			break
	if eq_move == null:
		push_error("FAIL setup: hanging horsexcannon not legal"); ok = false
	else:
		var net_eq: int = MangqiScaledAi._net_trade(beq, eq_move, MangqiPiece.ColorSide.RED)
		var horse_sv: int = MangqiScaledAi.V_HORSE
		print("SCALED_NEAR_EQ_NET=", net_eq, " horse_v=", horse_sv)
		if net_eq >= 0:
			push_error("FAIL setup want net<0 got %d" % net_eq); ok = false
		var eat12 := 0
		var eat5 := 0
		for t2 in 30:
			var a1b := MangqiScaledAi.new(_seeded(2000 + t2), 1)
			var a2b := MangqiScaledAi.new(_seeded(3000 + t2), 2)
			var a5b := MangqiScaledAi.new(_seeded(5000 + t2), 5)
			if _is_eq_eat(a1b.choose_move(beq, MangqiPiece.ColorSide.RED)):
				eat12 += 1
			if _is_eq_eat(a2b.choose_move(beq, MangqiPiece.ColorSide.RED)):
				eat12 += 1
			if _is_eq_eat(a5b.choose_move(beq, MangqiPiece.ColorSide.RED)):
				eat5 += 1
		if eat12 > 15:
			push_error("FAIL DIFF1/2 should rarely take hanging near-eq got %d/60" % eat12); ok = false
		else:
			print("SCALED_DIFF12_SKIP_NEAR_EQ_OK count=", eat12)
		if eat5 < 20:
			push_error("FAIL DIFF5 should take hanging near-eq got %d/30" % eat5); ok = false
		else:
			print("SCALED_DIFF5_TAKE_NEAR_EQ_OK count=", eat5)
	
	# UI classic 3 tiers (GPT/Grok/Sai), default Grok; Scaled API retained
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	root.add_child(home)
	await process_frame
	await process_frame
	home.accounts.current_player = {"username": "smoke", "rating": 1000}
	home._refresh_setup_diff_options()
	var texts: Array = []
	for i in home._setup_diff.item_count:
		texts.append(home._setup_diff.get_item_text(i))
	var want := ["GPT", "Grok", "Sai"]
	if texts != want:
		push_error("FAIL classic menu %s" % str(texts)); ok = false
	if home._setup_diff.get_selected_id() != 1:
		push_error("FAIL default not Grok"); ok = false
	# four / kam must NOT show 難度
	home._refresh_four_diff_options()
	home._refresh_kam_diff_options()
	for i in home._four_setup_diff.item_count:
		if str(home._four_setup_diff.get_item_text(i)).begins_with("難度"):
			push_error("FAIL four shows 難度"); ok = false
	for i in home._kam_setup_diff.item_count:
		if str(home._kam_setup_diff.get_item_text(i)).begins_with("難度"):
			push_error("FAIL kam shows 難度"); ok = false
	if ok:
		print("SCALED_UI_THREE_TIERS_OK")

	if ok:
		print("SMOKE_SCALED_AI_OK")
		quit(0)
	else:
		print("SMOKE_SCALED_AI_FAIL")
		quit(1)

func _seeded(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r

func _is_eq_eat(m: MangqiMove) -> bool:
	if m == null or m.is_flip:
		return false
	return m.from_x == 3 and m.from_y == 2 and m.to_x == 3 and m.to_y == 1
