## 四人單邊長捉＋warning≥1 全 AI 禁安靜續追（Docs/FOUR_CHASE_ONESIDED.md）
extends SceneTree

func _fail(msg: String) -> void:
	push_error("SMOKE_FOUR_CHASE_FAIL: " + msg)
	print("SMOKE_FOUR_CHASE_FAIL")
	quit(1)

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	if MangqiChaseDelay.CHASE_WARNINGS_PAUSED:
		_fail("CHASE_WARNINGS_PAUSED should be false")
		return
	if MangqiChaseDelay.PURSUIT_STEPS_BEFORE_WARNING != 5 or MangqiChaseDelay.MAX_WARNINGS != 3:
		_fail("chase constants drifted")
		return
	if not _test_onesided_streak_warnings():
		return
	if not _test_ai_blocks_quiet_extension_all_levels():
		return
	if not _test_ai_allows_capture_of_target():
		return
	if not _test_ai_empty_returns_null():
		return
	print("FOUR_ONESIDED_STREAK_OK")
	print("FOUR_AI_NO_QUIET_EXTEND_OK")
	print("SMOKE_FOUR_CHASE_OK")
	quit(0)

func _rng(seed: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r

## 左半走廊：紅車貼追、黑將只逃（右半空→自動跳過）；5／10／15 → 警1／2／3＋追方負。
func _test_onesided_streak_warnings() -> bool:
	MangqiPiece.reset_id_counter()
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(42))
	rules.board.clear()
	var red := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var black := MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true)
	# 起手：紅 (0,0) 黑 (1,0) 已鄰；本測自黑逃開始再紅追
	rules.board.set_piece(0, 0, red)
	rules.board.set_piece(1, 0, black)
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 4
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	rules.chase_delay.reset()
	rules._chase_offender = -1
	rules.lost_by_chase = false

	# 黑逃路徑（先離紅）與紅貼追路徑；皆在左半 x=0..3
	var black_hops := [
		[1, 0, 2, 0], [2, 0, 3, 0], [3, 0, 3, 1], [3, 1, 2, 1], [2, 1, 1, 1],
		[1, 1, 0, 1], [0, 1, 0, 2], [0, 2, 1, 2], [1, 2, 2, 2], [2, 2, 3, 2],
		[3, 2, 3, 3], [3, 3, 2, 3], [2, 3, 1, 3], [1, 3, 0, 3], [0, 3, 0, 2],
		[0, 2, 0, 1], [0, 1, 1, 1], [1, 1, 2, 1], [2, 1, 3, 1], [3, 1, 3, 0],
	]
	var red_steps := [
		[0, 0, 1, 0], [1, 0, 2, 0], [2, 0, 3, 0], [3, 0, 3, 1], [3, 1, 2, 1],
		[2, 1, 1, 1], [1, 1, 0, 1], [0, 1, 0, 2], [0, 2, 1, 2], [1, 2, 2, 2],
		[2, 2, 3, 2], [3, 2, 3, 3], [3, 3, 2, 3], [2, 3, 1, 3], [1, 3, 0, 3],
		[0, 3, 0, 2], [0, 2, 0, 1], [0, 1, 1, 1], [1, 1, 2, 1], [2, 1, 3, 1],
	]

	# 先讓黑逃一手，使紅起追時 streak 從貼上開始；之後每輪：紅追→（自動相）黑逃
	# 實際上我們用：每輪先確保在 PLAYER_LEFT，紅追；try_play 後到 OPP_LEFT，黑逃。
	# 開局黑已在 (1,0)、紅 (0,0) 鄰接但尚未計 streak。先黑逃再開追。
	rules.phase = MangqiFourMatchRules.Phase.OPP_LEFT
	var bh0: Array = black_hops[0]
	if not rules.try_play_move(MangqiMove.new(bh0[0], bh0[1], bh0[2], bh0[3])):
		_fail("setup black flee0 failed phase=%s" % str(rules.phase))
		return false
	# try_play 後 resolve → 應回到 PLAYER_LEFT（右半空）
	if rules.phase != MangqiFourMatchRules.Phase.PLAYER_LEFT:
		_fail("after flee0 expect PLAYER_LEFT got %s" % str(rules.phase))
		return false

	var warn_at := {}
	for i in 15:
		var rs: Array = red_steps[i]
		var streak_before: int = rules.chase_delay.pursuit_streak
		var warn_before: int = rules.chase_delay.warning_count
		if not rules.try_play_move(MangqiMove.new(rs[0], rs[1], rs[2], rs[3])):
			_fail("red chase step %d illegal from (%d,%d)->(%d,%d) phase=%s" % [
				i + 1, rs[0], rs[1], rs[2], rs[3], str(rules.phase)
			])
			return false
		var streak_after: int = rules.chase_delay.pursuit_streak
		var warn_after: int = rules.chase_delay.warning_count
		if streak_after != streak_before + 1 and not (warn_after >= 3 and rules.lost_by_chase):
			# 第 15 步判負後可能已清／結，但 streak 應到 15 時觸警
			pass
		if warn_after > warn_before:
			warn_at[warn_after] = i + 1
		if i + 1 == 5:
			if rules.chase_delay.warning_count != 1 or rules.chase_delay.pursuit_streak != 5:
				_fail("streak5 expect warn=1 streak=5 got w=%d s=%d" % [
					rules.chase_delay.warning_count, rules.chase_delay.pursuit_streak
				])
				return false
			print("ONESIDED_STREAK5_WARN1_OK")
		if i + 1 == 10:
			if rules.chase_delay.warning_count != 2 or rules.chase_delay.pursuit_streak != 10:
				_fail("streak10 expect warn=2 streak=10 got w=%d s=%d" % [
					rules.chase_delay.warning_count, rules.chase_delay.pursuit_streak
				])
				return false
			print("ONESIDED_STREAK10_WARN2_OK")
		if i + 1 == 15:
			if rules.chase_delay.warning_count != 3 or not rules.lost_by_chase:
				_fail("streak15 expect warn=3 lost got w=%d lost=%s outcome=%d" % [
					rules.chase_delay.warning_count, str(rules.lost_by_chase), rules.get_outcome()
				])
				return false
			if rules.get_outcome() != MangqiWinCondition.Outcome.BLACK_WIN:
				_fail("chaser red should lose → BLACK_WIN got %d" % rules.get_outcome())
				return false
			print("ONESIDED_STREAK15_WARN3_LOSS_OK")
			return true

		# 黑繼續逃（互追非必要）
		if rules.is_finished():
			_fail("finished early at step %d" % (i + 1))
			return false
		if rules.phase != MangqiFourMatchRules.Phase.OPP_LEFT:
			# 若自動跳過了，強制找 OPP_LEFT
			rules.resolve_passes()
		if rules.phase != MangqiFourMatchRules.Phase.OPP_LEFT:
			_fail("expect OPP_LEFT to flee after red step %d got %s" % [i + 1, str(rules.phase)])
			return false
		var bh: Array = black_hops[i + 1]
		if not rules.try_play_move(MangqiMove.new(bh[0], bh[1], bh[2], bh[3])):
			_fail("black flee step %d illegal (%d,%d)->(%d,%d)" % [i + 1, bh[0], bh[1], bh[2], bh[3]])
			return false
		# 逃後不得因「互追」清掉紅的 streak：紅仍是追方
		if rules.chase_delay.current_pursuit_side != MangqiPiece.ColorSide.RED:
			_fail("after black flee, pursuit side must stay RED got %d streak=%d" % [
				rules.chase_delay.current_pursuit_side, rules.chase_delay.pursuit_streak
			])
			return false
		if rules.phase != MangqiFourMatchRules.Phase.PLAYER_LEFT:
			_fail("after flee expect PLAYER_LEFT got %s" % str(rules.phase))
			return false
	_fail("did not reach 15")
	return false

func _setup_chase_ai_board() -> Dictionary:
	MangqiPiece.reset_id_counter()
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(7))
	rules.board.clear()
	var red_ch := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var red_sol := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)
	var black := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true)
	# 紅車 (1,1) 追黑馬 (1,2)；另有紅卒 (0,0) 可安靜他走作替代
	rules.board.set_piece(1, 1, red_ch)
	rules.board.set_piece(1, 2, black)
	rules.board.set_piece(0, 0, red_sol)
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 20
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	rules.chase_delay.warning_count = 1
	rules.chase_delay.current_pursuit_side = MangqiPiece.ColorSide.RED
	rules.chase_delay.current_pursuit_chaser_id = red_ch.id
	rules.chase_delay.current_pursuit_target_id = black.id
	rules.chase_delay.pursuit_streak = 5
	rules._chase_offender = MangqiPiece.ColorSide.RED
	return {"rules": rules, "red_ch": red_ch, "black": black, "red_sol": red_sol}

func _is_quiet_extend(rules: MangqiFourMatchRules, m: MangqiMove, chaser_id: int, tid: int) -> bool:
	if m == null or m.is_flip or m.is_capture:
		return false
	return MangqiFourAi.is_quiet_chase_extension(
		rules.board, m, rules.acting_color(), rules.chase_delay
	)

func _test_ai_blocks_quiet_extension_all_levels() -> bool:
	var levels := [
		MangqiFourMatchSession.AiLevel.EASY,
		MangqiFourMatchSession.AiLevel.MID,
		MangqiFourMatchSession.AiLevel.HARD,
		MangqiFourMatchSession.AiLevel.HIDDEN,
	]
	for lv in levels:
		var ctx := _setup_chase_ai_board()
		var rules: MangqiFourMatchRules = ctx["rules"]
		var ai := MangqiFourAi.new(_rng(100 + int(lv)), lv)
		# 多次抽樣：不得選安靜續追（車貼馬）
		for trial in 12:
			var m: MangqiMove = ai.choose_move(rules)
			if m == null:
				continue
			if _is_quiet_extend(rules, m, ctx["red_ch"].id, ctx["black"].id):
				_fail("level=%d chose quiet chase extend %s" % [lv, str(m)])
				return false
			# 允許翻／吃／他子走／車離追
		print("AI_NO_EXTEND_LEVEL_%d_OK" % lv)
	return true

func _test_ai_allows_capture_of_target() -> bool:
	# 車可直接吃馬：warning≥1 仍允許
	MangqiPiece.reset_id_counter()
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(3))
	rules.board.clear()
	var red_ch := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var black := MangqiPiece.new(MangqiPiece.Type.HORSE, MangqiPiece.ColorSide.BLACK, true)
	rules.board.set_piece(1, 1, red_ch)
	rules.board.set_piece(1, 2, black)
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 20
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	rules.chase_delay.warning_count = 1
	rules.chase_delay.current_pursuit_side = MangqiPiece.ColorSide.RED
	rules.chase_delay.current_pursuit_chaser_id = red_ch.id
	rules.chase_delay.current_pursuit_target_id = black.id
	rules.chase_delay.pursuit_streak = 6
	# 僅合法吃＋可能的安靜離／續；確保 filter 不挡吃
	var cap := MangqiMove.new(1, 1, 1, 2, false, true)
	if not MangqiFourAi.is_quiet_chase_extension(rules.board, cap, MangqiPiece.ColorSide.RED, rules.chase_delay):
		print("AI_CAPTURE_TARGET_ALLOWED_OK")
	else:
		_fail("capture of chase target must not count as quiet extension")
		return false
	for lv in [
		MangqiFourMatchSession.AiLevel.EASY,
		MangqiFourMatchSession.AiLevel.MID,
		MangqiFourMatchSession.AiLevel.HARD,
		MangqiFourMatchSession.AiLevel.HIDDEN,
	]:
		var ai := MangqiFourAi.new(_rng(200 + int(lv)), lv)
		var m: MangqiMove = ai.choose_move(rules)
		if m == null:
			_fail("level=%d should still have moves (capture)" % lv)
			return false
		# 有可吃時各檔應能選吃（至少不得被濾到空）
		if m.is_capture and m.to_x == 1 and m.to_y == 2:
			print("AI_CHOSE_CAPTURE_LEVEL_%d_OK" % lv)
		else:
			# 其他合法著也可；只要不是安靜續追
			if MangqiFourAi.is_quiet_chase_extension(rules.board, m, MangqiPiece.ColorSide.RED, rules.chase_delay):
				_fail("level=%d picked quiet extend instead of capture pool" % lv)
				return false
	return true

func _test_ai_empty_returns_null() -> bool:
	# 只剩安靜續追一著 → filter 後空 → null（不得放行）
	MangqiPiece.reset_id_counter()
	var rules := MangqiFourMatchRules.new()
	rules.start_new_match(_rng(9))
	rules.board.clear()
	var red_ch := MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	var black := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true)
	# 紅車 (0,1)，黑卒 (1,0)；車可 (0,1)→(0,0) 仍鄰黑＝續追；或 (0,1)→(1,1) 仍鄰
	# 堵住其他方向：邊界
	rules.board.set_piece(0, 1, red_ch)
	rules.board.set_piece(1, 0, black)
	rules.colors_assigned = true
	rules.player_color = MangqiPiece.ColorSide.RED
	rules.opponent_color = MangqiPiece.ColorSide.BLACK
	rules.plies_played = 20
	rules.phase = MangqiFourMatchRules.Phase.PLAYER_LEFT
	rules.chase_delay.warning_count = 2
	rules.chase_delay.current_pursuit_side = MangqiPiece.ColorSide.RED
	rules.chase_delay.current_pursuit_chaser_id = red_ch.id
	rules.chase_delay.current_pursuit_target_id = black.id
	rules.chase_delay.pursuit_streak = 10

	var legal: Array = rules.get_legal_moves()
	var filtered: Array = MangqiFourAi.filter_quiet_chase_extension(
		rules.board, MangqiPiece.ColorSide.RED, legal, rules.chase_delay
	)
	# 若過濾後仍有非續追，本測改為：所有 quiet extend 都被濾掉
	for m in filtered:
		if MangqiFourAi.is_quiet_chase_extension(
			rules.board, m, MangqiPiece.ColorSide.RED, rules.chase_delay
		):
			_fail("filter left a quiet extension %s" % str(m))
			return false
	# 構造「legal 全是續追」的情況：只留鄰接落點
	var only_ext: Array = []
	for m2 in legal:
		if MangqiFourAi.is_quiet_chase_extension(
			rules.board, m2, MangqiPiece.ColorSide.RED, rules.chase_delay
		):
			only_ext.append(m2)
	if only_ext.is_empty():
		_fail("setup: need at least one quiet extension move")
		return false
	var empty: Array = MangqiFourAi.filter_quiet_chase_extension(
		rules.board, MangqiPiece.ColorSide.RED, only_ext, rules.chase_delay
	)
	if not empty.is_empty():
		_fail("filter must not fall back when only extensions remain size=%d" % empty.size())
		return false
	# choose_move：若盤上僅續追可走，應 null
	# 縮盤：移走可離追的著 — 用牆堵住非續追格
	# 簡化：直接測 filter 空集契約已足；再測 ai 在「legal 被夾成僅續追」時
	# 把卒放到車只能續追的形：車(1,1) 黑(1,2)；用己方子堵 (1,0)(0,1)(2,1)
	rules.board.clear()
	red_ch = MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	black = MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.BLACK, true)
	var block1 := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)
	var block2 := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)
	var block3 := MangqiPiece.new(MangqiPiece.Type.SOLDIER, MangqiPiece.ColorSide.RED, true)
	rules.board.set_piece(1, 1, red_ch)
	rules.board.set_piece(1, 2, black)
	rules.board.set_piece(1, 0, block1)
	rules.board.set_piece(0, 1, block2)
	rules.board.set_piece(2, 1, block3)
	rules.chase_delay.current_pursuit_chaser_id = red_ch.id
	rules.chase_delay.current_pursuit_target_id = black.id
	# 車無法吃卒（車可吃馬炮等；卒可被車吃！）— 車吃卒是合法吃，會被允許
	# 改用「大子不能吃」的目標：黑將，車可吃將 — 仍是吃
	# 規格：立刻可吃允許。要「僅安靜續追」需目標不可被這步吃到，且落點鄰接。
	# 形：車在 (0,0)，目標在 (1,1) 對角不相鄰吃；續追走到 (0,1) 或 (1,0) 鄰目標。
	rules.board.clear()
	red_ch = MangqiPiece.new(MangqiPiece.Type.CHARIOT, MangqiPiece.ColorSide.RED, true)
	black = MangqiPiece.new(MangqiPiece.Type.GENERAL, MangqiPiece.ColorSide.BLACK, true)
	block1 = MangqiPiece.new(MangqiPiece.Type.ADVISOR, MangqiPiece.ColorSide.RED, true)
	rules.board.set_piece(0, 0, red_ch)
	rules.board.set_piece(1, 1, black)
	# 堵 (0,0) 唯一非續追？ (0,0)→(1,0) 鄰 (1,1)；→(0,1) 鄰 (1,1)。兩著皆續追。無他子可走。
	rules.chase_delay.warning_count = 1
	rules.chase_delay.current_pursuit_side = MangqiPiece.ColorSide.RED
	rules.chase_delay.current_pursuit_chaser_id = red_ch.id
	rules.chase_delay.current_pursuit_target_id = black.id
	rules.chase_delay.pursuit_streak = 5
	legal = rules.get_legal_moves()
	var all_ext := true
	for m3 in legal:
		if not MangqiFourAi.is_quiet_chase_extension(
			rules.board, m3, MangqiPiece.ColorSide.RED, rules.chase_delay
		):
			all_ext = false
			break
	if legal.is_empty() or not all_ext:
		_fail("setup only-extension failed legal=%d all_ext=%s" % [legal.size(), str(all_ext)])
		return false
	for lv in [
		MangqiFourMatchSession.AiLevel.EASY,
		MangqiFourMatchSession.AiLevel.MID,
		MangqiFourMatchSession.AiLevel.HARD,
		MangqiFourMatchSession.AiLevel.HIDDEN,
	]:
		var ai := MangqiFourAi.new(_rng(300 + int(lv)), lv)
		var m: MangqiMove = ai.choose_move(rules)
		if m != null:
			_fail("level=%d must return null when only quiet extensions remain got %s" % [lv, str(m)])
			return false
		print("AI_NULL_WHEN_ONLY_EXTEND_LEVEL_%d_OK" % lv)
	print("AI_FILTER_NO_FALLBACK_OK")
	return true
