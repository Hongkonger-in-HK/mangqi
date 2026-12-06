## Four-mode AI. Level-aware; preserve pieces / layout before greedy captures.
## Uses half-legal moves from MangqiFourMatchRules.
## HARD／HIDDEN＝四人超Sai：每座位 seat_moves 自數，mm<10 走 Sai（handoff 關），mm≥10 走 Scaled agr=5；半盤 restrict＋半盤 lead。
## AiLevel.SAI＝純 Sai（handoff 關，對照）；不走四人 Scaled handoff。
## GEMINI／DOUBAO：薄接 MangqiGeminiAi／MangqiDoubaoAi（同款 restrict）；失敗回 mid 桶。
## 其餘檔：半盤仍有對手禁純翻、清場第一、有安全吃必吃(net>=0)、
## 清半盤後必越河、半盤清場階段 1-ply（開局暗子多勿硬套）。
class_name MangqiFourAi
extends RefCounted

var _rng: RandomNumberGenerator
var level: MangqiFourMatchSession.AiLevel = MangqiFourMatchSession.AiLevel.HARD
## Shared Sai brain for HARD／HIDDEN／SAI；null otherwise.
var _sai: MangqiSaiAi = null
## Lazy Scaled agr=5 for 四人超Sai（HARD／HIDDEN）handoff；null until mm≥10.
var _scaled5: MangqiScaledAi = null
## Per-seat ply counts [PL, OL, PR, OR] for 四人超Sai handoff；不得共用全域 moves_made。
var seat_moves: Array = [0, 0, 0, 0]
## Smoke／debug：上次選腦 "sai" | "scaled5" | ""。
var last_chao_sai_path: String = ""
## Shared Gemini／Doubao brains for those levels；null otherwise.
var _gemini: MangqiGeminiAi = null
var _doubao: MangqiDoubaoAi = null
## 四人超Sai：座位滿此手数後改走 Scaled agr=5（經典 Sai HANDOFF_MOVES=20 不動）。
const CHAO_SAI_HANDOFF_MOVES: int = 10

func _init(rng: RandomNumberGenerator = null, ai_level: int = MangqiFourMatchSession.AiLevel.HARD) -> void:
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()
	level = ai_level as MangqiFourMatchSession.AiLevel
	if (
		level == MangqiFourMatchSession.AiLevel.HARD
		or level == MangqiFourMatchSession.AiLevel.HIDDEN
		or level == MangqiFourMatchSession.AiLevel.SAI
	):
		_sai = MangqiSaiAi.new(_rng)
		_sai.handoff_enabled = false
	elif level == MangqiFourMatchSession.AiLevel.GEMINI:
		# 2026-11-01 下架：相容映射 Grok(MID) 桶
		push_warning("Four AiLevel.GEMINI deprecated → MID/Grok")
		level = MangqiFourMatchSession.AiLevel.MID
	elif level == MangqiFourMatchSession.AiLevel.DOUBAO:
		_doubao = MangqiDoubaoAi.new(_rng)

func reset_sai_script() -> void:
	if _sai != null:
		_sai.reset_script()
		_sai.handoff_enabled = false
	seat_moves = [0, 0, 0, 0]
	last_chao_sai_path = ""
	if _scaled5 != null:
		_scaled5.moves_made = 0
		_scaled5.restrict_to_legal = []
		_scaled5.lead_half_cols = []

func choose_move(rules: MangqiFourMatchRules) -> MangqiMove:
	if rules == null:
		return null
	var legal_all: Array = rules.get_legal_moves()
	if legal_all.is_empty():
		return null
	var side: int = rules.acting_color()
	if side < 0:
		return _pick_flip_or_any(legal_all)

	var board: MangqiBoard = rules.board
	# 單邊長捉：warning≥1 時全難度硬禁同段安靜續追。
	# t620：濾空不要直接 null 跳過 — 改選非續追的翻／吃／遠離。
	var legal: Array = filter_quiet_chase_extension(board, side, legal_all, rules.chase_delay)
	if legal.is_empty():
		legal = _escape_non_chase_moves(board, side, legal_all, rules.chase_delay)
		if legal.is_empty():
			return null
	# 2026-11-22 禁送子硬閘：套在真正選步出口之前，含超Sai／Sai／Scaled 早回。
	var legal_pre_sac: Array = legal.duplicate()
	legal = MangqiAiEval.filter_sacrifice_moves(board, side, legal)
	if legal.is_empty():
		# 勿因禁送子濾空而 skip 座位；回退到濾長捉後的集合，再不行才 escape。
		legal = legal_pre_sac
		if legal.is_empty():
			legal = _escape_non_chase_moves(board, side, legal_all, rules.chase_delay)
		if legal.is_empty():
			return null

	# t620 四人殘局：可立刻吃光則必走（所有難度出口）。
	var wipe_move: MangqiMove = _pick_wipe_move(board, side, legal)
	if wipe_move != null:
		return wipe_move

	# 尚有未翻敵暗且存在安全翻時，即使未警告也不要安靜貼追。
	if _has_unrevealed_enemy(board, side) and _has_safe_flip(board, side, legal):
		var no_stick: Array = _filter_quiet_pursuit_any_warning(board, side, legal, rules.chase_delay)
		if not no_stick.is_empty():
			legal = no_stick

	var hang_before: int = MangqiAiEval.hanging_own_value(board, side)
	var gen_threat: bool = MangqiAiEval.own_general_threatened(board, side)
	var dark: int = MangqiAiEval.count_dark(board)
	var is_hard: bool = (
		level == MangqiFourMatchSession.AiLevel.HARD
		or level == MangqiFourMatchSession.AiLevel.HIDDEN
		or level == MangqiFourMatchSession.AiLevel.SAI
	)
	var is_gemini: bool = level == MangqiFourMatchSession.AiLevel.GEMINI
	var is_doubao: bool = level == MangqiFourMatchSession.AiLevel.DOUBAO

	var flips: Array = []
	var safe_caps: Array = []
	var risky_caps: Array = []
	var defense: Array = []
	var safe_quiet: Array = []
	var unsafe: Array = []

	for m in legal:
		if m.is_flip:
			flips.append(m)
			continue
		var free: bool = MangqiAiEval.gives_free_capture(board, m, side)
		var net: int = MangqiAiEval.net_trade(board, m, side)
		var gain: int = MangqiAiEval.capture_gain(board, m)
		var sim: MangqiBoard = MangqiAiEval.simulate_move(board, m, side)
		var hang_after: int = MangqiAiEval.hanging_own_value(sim, side)
		var gen_ok: bool = not MangqiAiEval.own_general_threatened(sim, side)

		if gain > 0 or m.is_capture:
			# HARD：net>=0 視為安全吃（對齊 sim missed_safe）；他檔仍 net>0
			var safe_net: bool = (net >= 0) if is_hard else (net > 0)
			if not free and safe_net:
				safe_caps.append(m)
			elif MangqiAiEval.is_general_capture(board, m) and net >= 0:
				safe_caps.append(m)
			else:
				risky_caps.append(m)
			continue
		if hang_after < hang_before or (gen_threat and gen_ok):
			if not free:
				defense.append(m)
			else:
				unsafe.append(m)
			continue
		if not free:
			safe_quiet.append(m)
		else:
			unsafe.append(m)

	# t620：減子安全著排前（加權，非整局強制）。
	safe_caps = _prefer_reduce_caps(board, side, safe_caps)

	# HARD／HIDDEN＝四人超Sai；SAI＝純 Sai。半盤 restrict；不中再回桶／_choose_hard。
	if is_hard and _sai != null:
		var chao: bool = (
			level == MangqiFourMatchSession.AiLevel.HARD
			or level == MangqiFourMatchSession.AiLevel.HIDDEN
		)
		var phase_i: int = int(rules.phase) % 4
		var mm: int = int(seat_moves[phase_i]) if phase_i < seat_moves.size() else 0
		var brain_move: MangqiMove = null
		last_chao_sai_path = ""
		if chao and mm >= CHAO_SAI_HANDOFF_MOVES:
			brain_move = _choose_scaled5(rules, legal, side, mm)
			if brain_move != null and is_quiet_chase_extension(board, brain_move, side, rules.chase_delay):
				brain_move = null
			if brain_move != null:
				seat_moves[phase_i] = mm + 1
				last_chao_sai_path = "scaled5"
				return MangqiAiEval.apply_sacrifice_gate(board, side, legal, brain_move)
			# Scaled 回步不在 legal／安靜續追 → 丟棄，回落 HARD 桶
		else:
			# mm<10（超Sai）或純 SAI：Sai；強制 handoff_enabled=false（禁用經典 20 手切換）
			_sai.moves_made = mm if chao else _sai.moves_made
			_sai.handoff_enabled = false
			brain_move = _choose_sai(rules, legal, side)
			if brain_move != null and is_quiet_chase_extension(board, brain_move, side, rules.chase_delay):
				brain_move = null
			if brain_move != null:
				if chao:
					seat_moves[phase_i] = _sai.moves_made
				last_chao_sai_path = "sai"
				return MangqiAiEval.apply_sacrifice_gate(board, side, legal, brain_move)

	# GEMINI／DOUBAO：先走對應腦（半盤 restrict）；失敗回 mid 桶。
	if is_gemini and _gemini != null:
		var g_move: MangqiMove = _choose_gemini(rules, legal, side)
		if g_move != null and is_quiet_chase_extension(board, g_move, side, rules.chase_delay):
			g_move = null
		if g_move != null:
			return MangqiAiEval.apply_sacrifice_gate(board, side, legal, g_move)
	if is_doubao and _doubao != null:
		var d_move: MangqiMove = _choose_doubao(rules, legal, side)
		if d_move != null and is_quiet_chase_extension(board, d_move, side, rules.chase_delay):
			d_move = null
		if d_move != null:
			return MangqiAiEval.apply_sacrifice_gate(board, side, legal, d_move)

	# HARD：有安全吃時不得被防衛搶先（修 missed_safe_cap）
	if is_hard and safe_caps.size() > 0:
		return _pick_best_capture(board, safe_caps, side, rules.current_half())

	if defense.size() > 0 and (hang_before > 0 or gen_threat):
		return _pick(defense)

	match level:
		MangqiFourMatchSession.AiLevel.HARD, MangqiFourMatchSession.AiLevel.HIDDEN, MangqiFourMatchSession.AiLevel.SAI:
			return _choose_hard(rules, flips, safe_caps, risky_caps, defense, safe_quiet, unsafe, legal, dark, hang_before)
		MangqiFourMatchSession.AiLevel.MID, MangqiFourMatchSession.AiLevel.GEMINI, MangqiFourMatchSession.AiLevel.DOUBAO:
			return _choose_mid(flips, safe_caps, risky_caps, defense, safe_quiet, unsafe, legal, dark)
		_:
			return _choose_easy(flips, safe_caps, risky_caps, defense, safe_quiet, unsafe, legal, dark)

func _choose_easy(flips, safe_caps, risky_caps, defense, safe_quiet, unsafe, legal, dark: int) -> MangqiMove:
	if dark >= 20 and flips.size() > 0 and _rng.randf() < 0.75:
		return _pick(flips)
	if safe_caps.size() > 0:
		return _pick(safe_caps)
	if safe_quiet.size() > 0 and _rng.randf() < 0.65:
		return _pick(safe_quiet)
	if flips.size() > 0 and _rng.randf() < 0.50:
		return _pick(flips)
	if risky_caps.size() > 0 and _rng.randf() < 0.40:
		return _pick(risky_caps)
	if defense.size() > 0:
		return _pick(defense)
	if safe_quiet.size() > 0:
		return _pick(safe_quiet)
	if flips.size() > 0:
		return _pick(flips)
	if risky_caps.size() > 0:
		return _pick(risky_caps)
	if unsafe.size() > 0:
		return _pick(unsafe)
	return _pick(legal)

func _choose_mid(flips, safe_caps, risky_caps, defense, safe_quiet, unsafe, legal, dark: int) -> MangqiMove:
	if safe_caps.size() > 0:
		return _pick(safe_caps)
	if defense.size() > 0:
		return _pick(defense)
	if dark >= 16 and flips.size() > 0:
		return _pick(flips)
	if dark >= 10 and flips.size() > 0 and _rng.randf() < 0.55:
		return _pick(flips)
	if safe_quiet.size() > 0:
		return _pick(safe_quiet)
	if flips.size() > 0:
		return _pick(flips)
	if risky_caps.size() > 0 and _rng.randf() < 0.25:
		return _pick(risky_caps)
	if unsafe.size() > 0:
		return _pick(unsafe)
	return _pick(legal)

func _choose_hard(
	rules: MangqiFourMatchRules,
	flips, safe_caps, risky_caps, defense, safe_quiet, unsafe, legal,
	dark: int, hang_before: int
) -> MangqiMove:
	var board: MangqiBoard = rules.board
	var side: int = rules.acting_color()
	var half: int = rules.current_half()
	var long_game: bool = rules.plies_played >= 150
	var opp_half: int = _count_opp_on_half(board, side, half)
	var opp_rev: int = _count_opp_revealed_on_half(board, side, half)
	var cleared: bool = rules.half_cleared_for(side, half)
	# 開局：暗子很多；清場階段：有明對手／已清／長局／暗子已降
	var opening: bool = dark >= 20
	var clearing_phase: bool = (not opening) and (opp_rev > 0 or cleared or long_game or dark <= 14)

	var flips_use: Array = flips
	# 被掛禁翻
	if hang_before > 0:
		flips_use = []
	# §7：半盤仍有對手明子 → 禁純翻（暗子對手仍允許翻以開資訊）
	if opp_rev > 0 and not opening:
		# 若有安靜靠近／防衛可走才禁；否則保留翻免癱瘓
		if safe_quiet.size() > 0 or defense.size() > 0 or risky_caps.size() > 0:
			flips_use = []

	# 1) 安全吃必吃（已在 choose_move 前置；此處再保險）
	if safe_caps.size() > 0:
		return _pick_best_capture(board, safe_caps, side, half)

	# 2) 清半盤後：可越河則必越河；否則必朝河走
	if cleared and safe_quiet.size() > 0:
		var river: Array = _river_cross_moves(safe_quiet, half)
		if river.size() > 0:
			return _pick(river)
		var toward: Array = []
		for qm in safe_quiet:
			var td: int = (qm.to_x - qm.from_x) if half == MangqiFourMatchRules.Half.LEFT else (qm.from_x - qm.to_x)
			if td > 0:
				toward.append(qm)
		if toward.size() > 0:
			return _pick_scored_quiet(rules, toward, side, half, dark, hang_before, long_game)

	# 3) 防衛
	if defense.size() > 0 and hang_before > 0:
		return _pick(defense)

	# 4) 半盤 1-ply（清場階段；避開開局硬套）
	if clearing_phase:
		var ply_pool: Array = []
		for m in safe_quiet:
			ply_pool.append(m)
		for m2 in defense:
			ply_pool.append(m2)
		for m3 in risky_caps:
			# 僅淨交換不虧的 risky
			if MangqiAiEval.net_trade(board, m3, side) >= 0:
				ply_pool.append(m3)
		# 有明對手清場時不把翻納入 1-ply；無明對手可資訊翻
		if flips_use.size() > 0 and opp_rev == 0:
			for m4 in flips_use:
				ply_pool.append(m4)
		elif opening and flips_use.size() > 0:
			for m5 in flips_use:
				ply_pool.append(m5)
		if ply_pool.size() > 0:
			var best_ply: MangqiMove = _pick_half_ply1(rules, ply_pool, side, half, hang_before, dark, long_game)
			if best_ply != null:
				return best_ply

	# 5) 長局：淨賺／等價 risky 優先於無效翻
	if long_game and risky_caps.size() > 0:
		var eq: Array = []
		for rm in risky_caps:
			if MangqiAiEval.net_trade(board, rm, side) >= 0:
				eq.append(rm)
		if eq.size() > 0:
			return _pick_best_capture(board, eq, side, half)

	# 6) 半盤僅剩對手暗子 → 優先翻對手暗子以清場；開局亦可翻
	if flips_use.size() > 0 and opp_half > 0 and opp_rev == 0:
		var opp_flips: Array = _flips_on_opp_dark(board, flips_use, side, half)
		if opp_flips.size() > 0:
			return _pick(opp_flips)
		return _pick(flips_use)
	if opening and flips_use.size() > 0:
		return _pick(flips_use)

	# 7) 安靜：清半盤／越河／壓對手加權
	if safe_quiet.size() > 0:
		if cleared or long_game or opp_rev > 0 or opp_half > 0:
			return _pick_scored_quiet(rules, safe_quiet, side, half, dark, hang_before, long_game)
		return _pick(safe_quiet)

	if flips_use.size() > 0:
		return _pick(flips_use)
	if risky_caps.size() > 0:
		return _pick_best_capture(board, risky_caps, side, half)
	if defense.size() > 0:
		return _pick(defense)
	if unsafe.size() > 0:
		return _pick(unsafe)
	return _pick(legal)

## 半盤 1-ply：材質 + (−半盤對手)×大係數 + 越河紅利 − 掛子
func _pick_half_ply1(
	rules: MangqiFourMatchRules, pool: Array, side: int, half: int,
	hang_before: int, dark: int, long_game: bool
) -> MangqiMove:
	var board: MangqiBoard = rules.board
	var cleared: bool = rules.half_cleared_for(side, half)
	var best: MangqiMove = null
	var best_s: int = -2147483648
	var opp_before: int = _count_opp_on_half(board, side, half)
	for m in pool:
		if m == null:
			continue
		var s: int = 0
		if m.is_flip:
			var opp_rev_b: int = _count_opp_revealed_on_half(board, side, half)
			var piece: MangqiPiece = board.get_piece(m.from_x, m.from_y)
			# 有明對手時翻大罰；僅暗對手時允許翻，且優先翻對手暗子
			if opp_rev_b > 0:
				s = -800
			else:
				s = 80 + dark
				if piece != null and not piece.is_revealed and int(piece.color) != side and _is_on_half_x(m.from_x, half):
					s += 500  # 翻半盤對手暗子＝清場進度
			if hang_before > 0:
				s -= 2000
		else:
			var gain: int = MangqiAiEval.capture_gain(board, m)
			var net: int = MangqiAiEval.net_trade(board, m, side)
			var sim: MangqiBoard = MangqiAiEval.simulate_move(board, m, side)
			var hang_after: int = MangqiAiEval.hanging_own_value(sim, side)
			var opp_after: int = _count_opp_on_half(sim, side, half)
			# 材質／吃
			s += MangqiAiEval.material_balance(sim, side)
			if gain > 0:
				s += gain * 3 + net * 2
				if net >= 0 and not MangqiAiEval.gives_free_capture(board, m, side):
					s += 800
			# 清半盤第一優先（尤重明子）
			var opp_rev_before: int = _count_opp_revealed_on_half(board, side, half)
			var opp_rev_after: int = _count_opp_revealed_on_half(sim, side, half)
			s += (opp_before - opp_after) * 400
			s += (opp_rev_before - opp_rev_after) * 900
			if opp_rev_after < opp_rev_before:
				s += 350
			# 靠近半盤明對手
			if opp_rev_before > 0 and opp_rev_after >= opp_rev_before:
				s += _approach_opp_bonus(board, m, side, half) * 3
			elif opp_before > 0 and opp_after >= opp_before:
				s += _approach_opp_bonus(board, m, side, half)
			# 越河
			var is_river: bool = (m.from_x == 3 and m.to_x == 4) or (m.from_x == 4 and m.to_x == 3)
			if is_river and (cleared or rules.half_cleared_for(side, half)):
				s += 2000
			elif cleared:
				var toward: int = (m.to_x - m.from_x) if half == MangqiFourMatchRules.Half.LEFT else (m.from_x - m.to_x)
				if toward > 0:
					s += 300 + toward * 80
			# 掛子
			if hang_after > hang_before:
				s -= (hang_after - hang_before) * 2 + 400
			elif hang_after < hang_before:
				s += (hang_before - hang_after) / 2 + 100
			if MangqiAiEval.own_general_threatened(sim, side):
				s -= 5000
			if long_game and gain == 0 and not is_river:
				s -= 80
		if s > best_s:
			best_s = s
			best = m
	return best

func _river_cross_moves(quiets: Array, half: int) -> Array:
	var out: Array = []
	for m in quiets:
		if m == null or m.is_flip:
			continue
		var is_river: bool = (m.from_x == 3 and m.to_x == 4) or (m.from_x == 4 and m.to_x == 3)
		if not is_river:
			continue
		# 從當前半盤跨出去
		if half == MangqiFourMatchRules.Half.LEFT and m.from_x == 3 and m.to_x == 4:
			out.append(m)
		elif half == MangqiFourMatchRules.Half.RIGHT and m.from_x == 4 and m.to_x == 3:
			out.append(m)
	return out

func _pick_best_capture(board: MangqiBoard, caps: Array, side: int = -1, half: int = -1) -> MangqiMove:
	if caps.is_empty():
		return null
	var best: MangqiMove = null
	var best_key: int = -2147483648
	for m in caps:
		var gain: int = MangqiAiEval.capture_gain(board, m)
		var net: int = MangqiAiEval.net_trade(board, m, side) if side >= 0 else gain
		var key: int = gain * 10 + net
		var target: MangqiPiece = board.get_piece(m.to_x, m.to_y)
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if target != null and mover != null and target.is_revealed:
			if target.type == MangqiPiece.Type.GENERAL and mover.type == MangqiPiece.Type.SOLDIER:
				key += 5000
			elif MangqiCaptureRules.get_rank(mover.type) == MangqiCaptureRules.get_rank(target.type):
				key += 30
			key += (7 - int(MangqiCaptureRules.get_rank(target.type))) * 20
			if half >= 0 and side >= 0 and _is_on_half_x(m.to_x, half) and int(target.color) != side:
				key += 120
		if key > best_key:
			best_key = key
			best = m
	return best if best != null else _pick(caps)

func _pick_scored_quiet(
	rules: MangqiFourMatchRules, quiets: Array, side: int, half: int,
	dark: int, hang_before: int, long_game: bool
) -> MangqiMove:
	var board: MangqiBoard = rules.board
	var cleared: bool = rules.half_cleared_for(side, half)
	var best: MangqiMove = null
	var best_s: int = -2147483648
	for m in quiets:
		var s: int = 10
		var sim: MangqiBoard = MangqiAiEval.simulate_move(board, m, side)
		var is_river: bool = (m.from_x == 3 and m.to_x == 4) or (m.from_x == 4 and m.to_x == 3)
		if is_river and cleared:
			s += 800
		elif cleared:
			var toward: int = (m.to_x - m.from_x) if half == MangqiFourMatchRules.Half.LEFT else (m.from_x - m.to_x)
			if toward > 0:
				s += 150 + toward * 50
		var before: int = _count_opp_on_half(board, side, half)
		var after: int = _count_opp_on_half(sim, side, half)
		if after < before:
			s += (before - after) * 250
		elif before > 0 and _is_on_half_x(m.to_x, half):
			s += _approach_opp_bonus(board, m, side, half)
		if long_game:
			s -= 40
		var hang_after: int = MangqiAiEval.hanging_own_value(sim, side)
		if hang_after > hang_before:
			s -= 250
		if s > best_s:
			best_s = s
			best = m
	return best if best != null else _pick(quiets)

func _is_on_half_x(x: int, half: int) -> bool:
	if half == MangqiFourMatchRules.Half.LEFT:
		return x >= 0 and x <= 3
	return x >= 4 and x <= 7

func _count_opp_on_half(board: MangqiBoard, side: int, half: int) -> int:
	var n: int = 0
	var cols: Array = (
		MangqiFourMatchRules.LEFT_COLS if half == MangqiFourMatchRules.Half.LEFT
		else MangqiFourMatchRules.RIGHT_COLS
	)
	for x in cols:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and p.is_on_board and int(p.color) != side:
				n += 1
	return n

## 半盤對手明子（禁翻／清場壓力用；暗子仍需翻才能互動）
func _count_opp_revealed_on_half(board: MangqiBoard, side: int, half: int) -> int:
	var n: int = 0
	var cols: Array = (
		MangqiFourMatchRules.LEFT_COLS if half == MangqiFourMatchRules.Half.LEFT
		else MangqiFourMatchRules.RIGHT_COLS
	)
	for x in cols:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and p.is_on_board and p.is_revealed and int(p.color) != side:
				n += 1
	return n

func _approach_opp_bonus(board: MangqiBoard, move: MangqiMove, side: int, half: int) -> int:
	var cols: Array = (
		MangqiFourMatchRules.LEFT_COLS if half == MangqiFourMatchRules.Half.LEFT
		else MangqiFourMatchRules.RIGHT_COLS
	)
	var best_before: int = 999
	var best_after: int = 999
	for x in cols:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or int(p.color) == side:
				continue
			var db: int = absi(move.from_x - x) + absi(move.from_y - y)
			var da: int = absi(move.to_x - x) + absi(move.to_y - y)
			if db < best_before:
				best_before = db
			if da < best_after:
				best_after = da
	if best_after < best_before:
		return (best_before - best_after) * 45
	return 0


func _flips_on_opp_dark(board: MangqiBoard, flips: Array, side: int, half: int) -> Array:
	var out: Array = []
	for m in flips:
		if m == null or not m.is_flip:
			continue
		if not _is_on_half_x(m.from_x, half):
			continue
		var p: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if p != null and p.is_on_board and not p.is_revealed and int(p.color) != side:
			out.append(m)
	return out

func _pick_flip_or_any(legal: Array) -> MangqiMove:
	var flips: Array = []
	for m in legal:
		if m.is_flip:
			flips.append(m)
	if flips.size() > 0:
		return _pick(flips)
	return _pick(legal)

func _pick(list: Array) -> MangqiMove:
	return list[_rng.randi_range(0, list.size() - 1)]



## t620：模擬後對方 0 子 → 必走。只活在四人出口。
func _pick_wipe_move(board: MangqiBoard, side: int, legal: Array) -> MangqiMove:
	if board == null or legal.is_empty() or side < 0:
		return null
	var opp: int = MangqiPiece.ColorSide.BLACK if side == MangqiPiece.ColorSide.RED else MangqiPiece.ColorSide.RED
	var wipe: Array = []
	for m in legal:
		if m == null or m.is_flip:
			continue
		var sim: MangqiBoard = MangqiAiEval.simulate_move(board, m, side as MangqiPiece.ColorSide)
		if sim != null and sim.count_pieces(opp as MangqiPiece.ColorSide) == 0:
			wipe.append(m)
	if wipe.is_empty():
		return null
	return _pick(wipe)


## 把會減少對方子數的安全吃排到前面（加權）。
func _prefer_reduce_caps(board: MangqiBoard, side: int, caps: Array) -> Array:
	if board == null or caps.is_empty() or side < 0:
		return caps
	var opp: int = MangqiPiece.ColorSide.BLACK if side == MangqiPiece.ColorSide.RED else MangqiPiece.ColorSide.RED
	var before: int = board.count_pieces(opp as MangqiPiece.ColorSide)
	var reduce: Array = []
	var other: Array = []
	for m in caps:
		if m == null:
			continue
		var sim: MangqiBoard = MangqiAiEval.simulate_move(board, m, side as MangqiPiece.ColorSide)
		if sim != null and sim.count_pieces(opp as MangqiPiece.ColorSide) < before:
			reduce.append(m)
		else:
			other.append(m)
	return reduce + other


func _has_unrevealed_enemy(board: MangqiBoard, side: int) -> bool:
	if board == null or side < 0:
		return false
	var opp: int = MangqiPiece.ColorSide.BLACK if side == MangqiPiece.ColorSide.RED else MangqiPiece.ColorSide.RED
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				continue
			if int(p.color) == opp and not p.is_revealed:
				return true
	return false


func _has_safe_flip(board: MangqiBoard, side: int, legal: Array) -> bool:
	if board == null or legal.is_empty() or side < 0:
		return false
	for m in legal:
		if m == null or not m.is_flip:
			continue
		if MangqiSaiAi.forbids_flip_own_dark_if_immediately_eaten(board, m.from_x, m.from_y, side as MangqiPiece.ColorSide):
			continue
		return true
	return false


## 與 is_quiet_chase_extension 類似，但**不要求** warning≥1（用於尚有敵暗時少空追）。
static func is_quiet_pursuit_stick(
	board: MangqiBoard, move: MangqiMove, side: int, chase: MangqiChaseDelay
) -> bool:
	if board == null or move == null or chase == null:
		return false
	if MangqiChaseDelay.CHASE_WARNINGS_PAUSED:
		return false
	if chase.current_pursuit_side != side or chase.pursuit_streak <= 0:
		return false
	if move.is_flip or move.is_capture:
		return false
	if MangqiAiEval.capture_gain(board, move) > 0:
		return false
	var dest: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	if dest != null:
		return false
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover == null or not mover.is_on_board or not mover.is_revealed:
		return false
	if int(mover.color) != side:
		return false
	if chase.current_pursuit_chaser_id >= 0 and mover.id != chase.current_pursuit_chaser_id:
		return false
	var tid: int = chase.current_pursuit_target_id
	if tid < 0:
		return false
	var dirs := [[1, 0], [-1, 0], [0, 1], [0, -1]]
	for d in dirs:
		var nx: int = move.to_x + int(d[0])
		var ny: int = move.to_y + int(d[1])
		if not board.is_in_bounds(nx, ny):
			continue
		var n: MangqiPiece = board.get_piece(nx, ny)
		if n != null and n.is_on_board and n.is_revealed and n.id == tid:
			return true
	return false


static func _filter_quiet_pursuit_any_warning(
	board: MangqiBoard, side: int, legal: Array, chase: MangqiChaseDelay
) -> Array:
	var out: Array = []
	for m in legal:
		if m == null:
			continue
		if is_quiet_pursuit_stick(board, m, side, chase):
			continue
		out.append(m)
	return out


## 濾長捉後若空：在剩餘合法著裡強制選非續追的翻／吃／遠離。真正無著才空。
func _escape_non_chase_moves(
	board: MangqiBoard, side: int, legal_all: Array, chase: MangqiChaseDelay
) -> Array:
	var flips: Array = []
	var caps: Array = []
	var away: Array = []
	for m in legal_all:
		if m == null:
			continue
		if is_quiet_chase_extension(board, m, side, chase):
			continue
		if m.is_flip:
			flips.append(m)
		elif m.is_capture or MangqiAiEval.capture_gain(board, m) > 0:
			caps.append(m)
		else:
			away.append(m)
	if not flips.is_empty():
		return flips
	if not caps.is_empty():
		return caps
	if not away.is_empty():
		return away
	return []


## warning≥1：是否為延長「同一段」安靜長捉（同追趕棋＋同目標、落點鄰接目標、非翻非吃）。
## 立刻可吃該目標不算續追（is_capture／落點有敵子 → false）。
static func is_quiet_chase_extension(
	board: MangqiBoard, move: MangqiMove, side: int, chase: MangqiChaseDelay
) -> bool:
	if board == null or move == null or chase == null:
		return false
	if MangqiChaseDelay.CHASE_WARNINGS_PAUSED:
		return false
	if chase.warning_count < 1:
		return false
	if chase.current_pursuit_side != side or chase.pursuit_streak <= 0:
		return false
	if move.is_flip or move.is_capture:
		return false
	if MangqiAiEval.capture_gain(board, move) > 0:
		return false
	var dest: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	if dest != null:
		return false
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover == null or not mover.is_on_board or not mover.is_revealed:
		return false
	if int(mover.color) != side:
		return false
	if chase.current_pursuit_chaser_id >= 0 and mover.id != chase.current_pursuit_chaser_id:
		return false
	var tid: int = chase.current_pursuit_target_id
	if tid < 0:
		return false
	var dirs := [[1, 0], [-1, 0], [0, 1], [0, -1]]
	for d in dirs:
		var nx: int = move.to_x + int(d[0])
		var ny: int = move.to_y + int(d[1])
		if not board.is_in_bounds(nx, ny):
			continue
		var n: MangqiPiece = board.get_piece(nx, ny)
		if n != null and n.is_on_board and n.is_revealed and n.id == tid:
			return true
	return false


## 過濾安靜續追。warning<1 或非追方不濾。空集不回退（規格：不得放行續追）。
static func filter_quiet_chase_extension(
	board: MangqiBoard, side: int, legal: Array, chase: MangqiChaseDelay
) -> Array:
	if chase == null or MangqiChaseDelay.CHASE_WARNINGS_PAUSED:
		return legal
	if chase.warning_count < 1:
		return legal
	if chase.current_pursuit_side != side or chase.pursuit_streak <= 0:
		return legal
	var out: Array = []
	for m in legal:
		if m == null:
			continue
		if is_quiet_chase_extension(board, m, side, chase):
			continue
		out.append(m)
	return out


## Scaled agr=5 entry for 四人超Sai（mm≥10）。半盤 restrict＋半盤 lead；回步須在 legal。
func _choose_scaled5(rules: MangqiFourMatchRules, legal: Array, side: int, mm: int) -> MangqiMove:
	if rules == null or legal.is_empty() or side < 0:
		return null
	if _scaled5 == null:
		_scaled5 = MangqiScaledAi.new(_rng, 5)
	_scaled5.restrict_to_legal = legal
	_scaled5.moves_made = maxi(mm, 20)  # 開 AGGRO 中局閘（四人開局較短）
	_scaled5.lead_half_cols = rules.half_cols(rules.current_half())
	var chase = rules.chase_delay if rules.chase_delay != null else null
	var move: MangqiMove = _scaled5.choose_move(rules.board, side as MangqiPiece.ColorSide, chase)
	_scaled5.restrict_to_legal = []
	_scaled5.lead_half_cols = []
	if move == null:
		return null
	for m in legal:
		if m == null:
			continue
		if (
			int(m.from_x) == int(move.from_x)
			and int(m.from_y) == int(move.from_y)
			and int(m.to_x) == int(move.to_x)
			and int(m.to_y) == int(move.to_y)
			and bool(m.is_flip) == bool(move.is_flip)
		):
			return move
	return null

## Sai entry with half-legal restrict. Returns null if Sai has no clipped move.
func _choose_sai(rules: MangqiFourMatchRules, legal: Array, side: int) -> MangqiMove:
	if _sai == null or rules == null or legal.is_empty() or side < 0:
		return null
	_sai.restrict_to_legal = legal
	var chase = rules.chase_delay if rules.chase_delay != null else null
	var move: MangqiMove = _sai.choose_move(rules.board, side as MangqiPiece.ColorSide, chase)
	_sai.restrict_to_legal = []
	if move == null:
		return null
	for m in legal:
		if m == null:
			continue
		if (
			int(m.from_x) == int(move.from_x)
			and int(m.from_y) == int(move.from_y)
			and int(m.to_x) == int(move.to_x)
			and int(m.to_y) == int(move.to_y)
			and bool(m.is_flip) == bool(move.is_flip)
		):
			return move
	return null

## Gemini entry with half-legal restrict. Returns null if no clipped move.
func _choose_gemini(rules: MangqiFourMatchRules, legal: Array, side: int) -> MangqiMove:
	if _gemini == null or rules == null or legal.is_empty() or side < 0:
		return null
	_gemini.restrict_to_legal = legal
	var chase = rules.chase_delay if rules.chase_delay != null else null
	var move: MangqiMove = _gemini.choose_move(rules.board, side as MangqiPiece.ColorSide, chase)
	_gemini.restrict_to_legal = []
	if move == null:
		return null
	for m in legal:
		if m == null:
			continue
		if (
			int(m.from_x) == int(move.from_x)
			and int(m.from_y) == int(move.from_y)
			and int(m.to_x) == int(move.to_x)
			and int(m.to_y) == int(move.to_y)
			and bool(m.is_flip) == bool(move.is_flip)
		):
			return move
	return null


## Doubao entry with half-legal restrict. Returns null if no clipped move.
func _choose_doubao(rules: MangqiFourMatchRules, legal: Array, side: int) -> MangqiMove:
	if _doubao == null or rules == null or legal.is_empty() or side < 0:
		return null
	_doubao.restrict_to_legal = legal
	var chase = rules.chase_delay if rules.chase_delay != null else null
	var move: MangqiMove = _doubao.choose_move(rules.board, side as MangqiPiece.ColorSide, chase)
	_doubao.restrict_to_legal = []
	if move == null:
		return null
	for m in legal:
		if m == null:
			continue
		if (
			int(m.from_x) == int(move.from_x)
			and int(m.from_y) == int(move.from_y)
			and int(m.to_x) == int(move.to_x)
			and int(m.to_y) == int(move.to_y)
			and bool(m.is_flip) == bool(move.is_flip)
		):
			return move
	return null

