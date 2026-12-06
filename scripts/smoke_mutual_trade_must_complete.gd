## Smoke: 同歸於盡須能換完＋將鄰明卒先解危. SMOKE_MUTUAL_TRADE_MUST_COMPLETE_OK
## Docs/AI_PATCH_MUTUAL_TRADE_MUST_COMPLETE_20261102.md
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true

	var f := FileAccess.open("res://scripts/ai/scaled_ai.gd", FileAccess.READ)
	var src: String = f.get_as_text()
	f.close()
	if (
		"_mutual_trade_completes" not in src
		or "_incomplete_general_stick" not in src
		or "_resolve_gen_adj_soldier_moves" not in src
	):
		push_error("FAIL scaled missing mutual-complete helpers")
		ok = false
	else:
		print("SRC_MUTUAL_COMPLETE_OK")

	# ------------------------------------------------------------------
	# 1) 將貼敵將但吃不回 → 不選該貼
	#    紅將 (2,1) 可走到 (3,1) 貼黑將 (4,1)；無卒可吃將；lead≥1
	# ------------------------------------------------------------------
	MangqiPiece.reset_id_counter()
	var b1 := MangqiBoard.new()
	b1.clear()
	b1.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	# 紅多車 → lead≥1；車遠離，勿形成真換
	b1.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	# 可翻暗＋閑象
	b1.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	b1.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	# 紅將 (2,1)→(3,1) 貼黑將 (4,1)：對方先手可吃我將；無他子可吃回 → incomplete
	var stick := MangqiMove.new(2, 1, 3, 1, false, false)
	var ai0 := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	var incomplete1: bool = ai0._incomplete_general_stick(b1, stick, MangqiPiece.ColorSide.RED)
	print("STICK_INCOMPLETE_HELPER=", incomplete1, " lead=", MangqiScaledAi.major_lead(b1, MangqiPiece.ColorSide.RED))
	if not incomplete1:
		push_error("FAIL helper must ban gen stick without other piece to finish trade")
		ok = false
	else:
		print("HELPER_INCOMPLETE_STICK_OK")

	var stick_hits := 0
	for i in 10:
		var rng := RandomNumberGenerator.new()
		rng.seed = 31000 + i
		var ai := MangqiScaledAi.new(rng, 5)
		var mv: MangqiMove = ai.choose_move(b1, MangqiPiece.ColorSide.RED)
		if mv != null and not mv.is_flip and int(mv.from_x) == 2 and int(mv.from_y) == 1:
			if MangqiBoard.are_adjacent(mv.to_x, mv.to_y, 4, 1):
				stick_hits += 1
		print("STICK i=%d %s" % [i, _fmt(mv)])
	print("STICK_HITS=", stick_hits)
	if stick_hits > 0:
		push_error("FAIL must not stick gen to enemy gen without completable trade hits=%d" % stick_hits)
		ok = false
	else:
		print("NO_INCOMPLETE_GEN_STICK_OK")

	# ------------------------------------------------------------------
	# 2) 將被明卒鄰 → 選逃或吃卒，不選翻／閑
	# ------------------------------------------------------------------
	MangqiPiece.reset_id_counter()
	var b2 := MangqiBoard.new()
	b2.clear()
	b2.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b2.set_piece(4, 1, MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true))  # 鄰卒
	# 逃格 (3,0)(3,2)(2,1) 空；另有可翻與閑象
	b2.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b2.set_piece(1, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b2.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	b2.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, false))
	# 黑將遠
	b2.set_piece(0, 3, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	# 紅車可吃卒？ (0,0) 不鄰。加一士可吃卒於 (4,0)→(4,1)
	b2.set_piece(4, 0, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))

	if not MangqiScaledAi.new()._own_gen_adj_revealed_soldier(b2, MangqiPiece.ColorSide.RED):
		push_error("FAIL setup gen-adj-soldier")
		ok = false
	else:
		print("SETUP_GEN_ADJ_SOL_OK")

	var resolve_hits := 0
	var bad_flip_idle := 0
	for i in 12:
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = 32000 + i * 3
		var ai2 := MangqiScaledAi.new(rng2, 5)
		ai2.prefer_own_flip = true
		ai2.omniscient = true
		var mv2: MangqiMove = ai2.choose_move(b2, MangqiPiece.ColorSide.RED)
		if mv2 == null:
			push_error("FAIL resolve null")
			ok = false
			continue
		var eat_sol := (not mv2.is_flip and int(mv2.to_x) == 4 and int(mv2.to_y) == 1)
		var flee_gen := (
			not mv2.is_flip
			and int(mv2.from_x) == 3
			and int(mv2.from_y) == 1
		)
		if eat_sol or flee_gen:
			resolve_hits += 1
		elif mv2.is_flip or (int(mv2.from_x) == 7 and int(mv2.from_y) == 3):
			bad_flip_idle += 1
		print("RESOLVE i=%d %s eat=%s flee=%s" % [i, _fmt(mv2), eat_sol, flee_gen])
	print("RESOLVE_HITS=", resolve_hits, " BAD_FLIP_IDLE=", bad_flip_idle)
	if resolve_hits < 10:
		push_error("FAIL gen-adj-soldier must flee/eat hits=%d" % resolve_hits)
		ok = false
	elif bad_flip_idle > 1:
		push_error("FAIL must not flip/idle under gen-adj-soldier bad=%d" % bad_flip_idle)
		ok = false
	else:
		print("GEN_ADJ_SOLDIER_RESOLVE_OK")

	# ------------------------------------------------------------------
	# 3) 雙車真能互吃換車且 lead≥1 → 仍選博
	# ------------------------------------------------------------------
	MangqiPiece.reset_id_counter()
	var b3 := MangqiBoard.new()
	b3.clear()
	b3.set_piece(0, 0, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.RED, true))
	b3.set_piece(2, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b3.set_piece(5, 0, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true))
	b3.set_piece(3, 1, MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.BLACK, true))
	b3.set_piece(3, 2, MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true))
	b3.set_piece(7, 3, MangqiPiece.new(MangqiPiece.Type.ELEPHANT, MangqiPiece.ColorSide.RED, true))
	b3.set_piece(6, 3, MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true))

	var probe := MangqiMove.new(2, 1, 3, 1, false, true)
	var ai3h := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	if not ai3h._mutual_trade_completes(b3, probe, MangqiPiece.ColorSide.RED):
		push_error("FAIL real chariot mutual must complete")
		ok = false
	else:
		print("HELPER_REAL_CHARIOT_TRADE_OK")

	var hit_ch := 0
	for i in 10:
		var rng3 := RandomNumberGenerator.new()
		rng3.seed = 33000 + i * 7
		var ai3 := MangqiScaledAi.new(rng3, 5)
		var mv3: MangqiMove = ai3.choose_move(b3, MangqiPiece.ColorSide.RED)
		if mv3 != null and not mv3.is_flip and int(mv3.to_x) == 3 and int(mv3.to_y) == 1:
			hit_ch += 1
		print("CH i=%d %s" % [i, _fmt(mv3)])
	print("HIT_CH=", hit_ch)
	if hit_ch < 8:
		push_error("FAIL must still take completable chariot mutual hits=%d" % hit_ch)
		ok = false
	else:
		print("REAL_MUTUAL_CHARIOT_OK")

	_finish(ok)

func _fmt(m: MangqiMove) -> String:
	if m == null:
		return "null"
	return "%d,%d→%d,%d flip=%s cap=%s" % [m.from_x, m.from_y, m.to_x, m.to_y, m.is_flip, m.is_capture]

func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_MUTUAL_TRADE_MUST_COMPLETE_OK")
		quit(0)
	else:
		print("SMOKE_MUTUAL_TRADE_MUST_COMPLETE_FAIL")
		quit(1)
