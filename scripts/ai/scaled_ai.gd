## Scaled aggression AI (難度1–5). 1-ply；自用權重表（勿污染 MangqiAiEval／Mid／Sai／GPT）。
## aggression 1=極保 … 5=極進吃／博；3=中間（走 _choose_with_eff，勿委託 Mid／Grok）。
## 2026-11-01: 權重 V2＋major_lead；DIFF3 取消 Mid 委託（AI_PATCH_DIFF3_NO_MID_DELEGATE_20261101.md）。
## LeadPress／雙優勢圍獵已取消；勿復原。
## Sai handoff：omniscient＋prefer_own_flip（選單 DIFF5 預設關；AI_PATCH_SAI_DIFF5_OMNI_FLIP_20261101.md）。
## major_lead≥2：棄小子（士／象／非末兵）殺敵明將／車（AI_PATCH_MAJOR_LEAD2_SAC_MINOR_20261101.md）。
## major_lead≥1：2打1協同＋同歸於盡換車／換將＋避長捉（AI_PATCH_MAJOR_LEAD_TWO_ON_ONE_20261101.md）。
## 同歸於盡須能換完＋將鄰明卒先解危（AI_PATCH_MUTUAL_TRADE_MUST_COMPLETE_20261102.md）。
## Sai V8 legacy：Sai≥10 handoff 關 TWO_ON_ONE／同歸於盡／MUST_COMPLETE，保留禁長捉（AI_PATCH_SAI_REVERT_V8_KEEP_CHASE_20261102.md）。
## DIFF5_AGGRO_V1（agr≥5）：第1–20 多翻多推進；第21+ 明棋優勢車／將推進；絕境換最大（AI_PATCH_DIFF5_AGGRO_V1_20261104.md）。
## DIFF5_AGGRO_V2（agr≥5∧moves≥20∧明棋領先）：車將推進／多翻／warn-once 禁同目標／多兌清暗逼殺（AI_PATCH_DIFF5_AGGRO_V2_20261104.md）。
## DIFF5_EAT_CHARIOT_BEFORE_CHASE：吃敵明車優先於將／車壓力閑步／逼殺閑步（AI_PATCH_DIFF5_EAT_CHARIOT_BEFORE_CHASE_20261105.md）。
## DIFF5_ANY_CAP_DURING_CHASE：推廣為任一敵明子合法吃（含等值兌）優先於 kill_pressure／pressure_quiet（AI_PATCH_DIFF5_ANY_CAP_DURING_CHASE_20261105.md）。
## REVERT_DIFF5_ANY_CAP_NO_LEAD：撤無-lead 閘；ANY_CAP 恢復綁 _diff5_aggro_v2_active（含明棋領先）（AI_PATCH_REVERT_DIFF5_ANY_CAP_NO_LEAD_20261105.md）。
## INTERRUPT_CHASE_INSTANT_CAP：agr≥5 時，kill_pressure／pressure_quiet 前安全立刻吃敵明大子／正淨（不綁 lead；與 ANY_CAP lead 閘分開）（AI_PATCH_INTERRUPT_CHASE_INSTANT_CAP_20261105.md）。
## NO_UNPIN_MAJOR_GUARD：agr≥5 閑步若拆護使己明車／大子新懸空（敵可白吃）則禁；均勢不強推車將／將拆護貼兵；逃將／淨吃／INTERRUPT 保留（AI_PATCH_NO_UNPIN_MAJOR_GUARD_20261105.md）。
class_name MangqiScaledAi
extends RefCounted

const SOLDIERS_PER_SIDE: int = 5

## Scaled 專用固定權重（勿寫入 MangqiAiEval.material_value）
const V_GENERAL: int = 10000
const V_CHARIOT: int = 9500
const V_HORSE: int = 2000
const V_CANNON: int = 1800
const V_ADVISOR: int = 50
const V_ELEPHANT: int = 40

var _rng: RandomNumberGenerator
var aggression: int = 3
## RR／smoke／self-increment.
var moves_made: int = 0
## Sai≥10 handoff only：可讀暗子 color／type（選單 DIFF5 保持 false）。
var omniscient: bool = false
## Sai≥10 handoff only：提高翻偏好且己暗優先（選單 DIFF5 保持 false）。
var prefer_own_flip: bool = false
## 長捉狀態（Sai handoff／選單 DIFF5 傳入；可空）。
var chase_ref: MangqiChaseDelay = null
## Sai≥10 handoff only：回 V8 能力集（關 2打1／同歸於盡／MUST_COMPLETE）；選單 DIFF 保持 false。
var sai_v8_legacy: bool = false
## 四人半盤 opt-in：非空時 _diff5_revealed_material／lead 只計這些欄的明子；空＝經典全盤（零行為差）。
var lead_half_cols: Array = []
## 四人半盤合法白名單（與 Sai 同形）；空＝不裁剪。
var restrict_to_legal: Array = []
## 禁送子出口閘用的本手盤面／合法著。
var _sac_board: MangqiBoard = null
var _sac_side: int = 0
var _sac_legal: Array = []

func _init(rng: RandomNumberGenerator = null, agr: int = 3) -> void:
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()
	aggression = clampi(agr, 1, 5)

## 固定棋種權重（兵請用 scaled_piece_value）
static func fixed_piece_value(t: MangqiPiece.Type) -> int:
	match t:
		MangqiPiece.Type.GENERAL:
			return V_GENERAL
		MangqiPiece.Type.CHARIOT:
			return V_CHARIOT
		MangqiPiece.Type.HORSE:
			return V_HORSE
		MangqiPiece.Type.CANNON:
			return V_CANNON
		MangqiPiece.Type.ADVISOR:
			return V_ADVISOR
		MangqiPiece.Type.ELEPHANT:
			return V_ELEPHANT
		MangqiPiece.Type.SOLDIER:
			return 45  # 靜態 fallback；動態請走 scaled_piece_value
		_:
			return 0

## 盤上己方／該色兵數（含暗子）
static func count_soldiers_on_board(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var n: int = 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				continue
			if p.color == side and p.type == MangqiPiece.Type.SOLDIER:
				n += 1
	return n

## 己方已死兵數（開局每方 5）
static func dead_soldiers(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	return clampi(SOLDIERS_PER_SIDE - count_soldiers_on_board(board, side), 0, SOLDIERS_PER_SIDE)

## Scaled 子力：side＝該棋擁有者。兵動態見規格六態。
static func scaled_piece_value(board: MangqiBoard, side: MangqiPiece.ColorSide, t: MangqiPiece.Type) -> int:
	if t != MangqiPiece.Type.SOLDIER:
		return fixed_piece_value(t)
	var opp: MangqiPiece.ColorSide = (
		MangqiPiece.ColorSide.BLACK
		if side == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)
	# 敵將已死 → 兵權重 10（低於士象）
	if not board.has_general(opp):
		return 10
	var dead: int = dead_soldiers(board, side)
	match dead:
		0:
			return 45
		1:
			return 400
		2:
			return 900
		3:
			return 1900
		_:
			# 4（或理論上 5）死：剩餘兵 ≈ 將車；選步須優先保護
			return 9750

## 明將＋明車差（暗子不算）
static func major_lead(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	return _count_revealed_majors(board, side) - _count_revealed_majors(board, _opp(side))

static func _opp(side: MangqiPiece.ColorSide) -> MangqiPiece.ColorSide:
	return (
		MangqiPiece.ColorSide.BLACK
		if side == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)

static func _count_revealed_majors(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var n: int = 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed:
				continue
			if p.color != side:
				continue
			if p.type == MangqiPiece.Type.GENERAL or p.type == MangqiPiece.Type.CHARIOT:
				n += 1
	return n

## major_lead ≥1 抬一檔、≥2 再抬一檔（上限 5）
static func effective_aggression(base: int, lead: int) -> int:
	var boost: int = 0
	if lead >= 1:
		boost += 1
	if lead >= 2:
		boost += 1
	return clampi(base + boost, 1, 5)

static func _capture_gain(board: MangqiBoard, move: MangqiMove) -> int:
	if move == null or move.is_flip:
		return 0
	var t: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	if t == null or not t.is_revealed:
		return 0
	return scaled_piece_value(board, t.color, t.type)

static func _mover_value(board: MangqiBoard, move: MangqiMove) -> int:
	if move == null or move.is_flip:
		return 0
	var p: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if p == null or not p.is_revealed:
		return 0
	return scaled_piece_value(board, p.color, p.type)

static func _net_trade(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> int:
	if move == null or move.is_flip:
		return 0
	var gain: int = _capture_gain(board, move)
	var sim: MangqiBoard = board.clone()
	var applied := MangqiMove.new(move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture)
	var t: MangqiPiece = sim.get_piece(applied.to_x, applied.to_y)
	if t != null and t.is_revealed and t.color != side:
		applied.is_capture = true
	sim.apply_move(applied)
	var hang: int = 0
	if MangqiAiEval.is_under_attack(sim, applied.to_x, applied.to_y, side):
		var landed: MangqiPiece = sim.get_piece(applied.to_x, applied.to_y)
		if landed != null:
			hang = scaled_piece_value(sim, landed.color, landed.type)
	return gain - hang

static func _hanging_own_value(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var total: int = 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed or p.color != side:
				continue
			if MangqiAiEval.is_under_attack(board, x, y, side):
				total += scaled_piece_value(board, side, p.type)
	return total

func _clip_legal(legal: Array) -> Array:
	if restrict_to_legal.is_empty() or legal.is_empty():
		return legal
	var out: Array = []
	for m in legal:
		if m == null:
			continue
		for a in restrict_to_legal:
			if a == null:
				continue
			if (
				int(a.from_x) == int(m.from_x)
				and int(a.from_y) == int(m.from_y)
				and int(a.to_x) == int(m.to_x)
				and int(a.to_y) == int(m.to_y)
				and bool(a.is_flip) == bool(m.is_flip)
			):
				out.append(m)
				break
	return out

func choose_move(board: MangqiBoard, side: MangqiPiece.ColorSide, chase: MangqiChaseDelay = null) -> MangqiMove:
	# 難度1–5 同一路徑（含 aggression==3）；Grok＝選單 Mid，非 DIFF3。
	if chase != null:
		chase_ref = chase
	var lead: int = major_lead(board, side)
	var eff: int = effective_aggression(aggression, lead)
	return _choose_with_eff(board, side, eff, lead)

func _choose_with_eff(board: MangqiBoard, side: MangqiPiece.ColorSide, eff: int, lead: int) -> MangqiMove:
	var legal: Array = _clip_legal(MangqiAiEval.legal_moves(board, side))
	if legal.is_empty():
		push_error("Scaled AI: no legal moves")
		return null
	legal = MangqiAiEval.filter_sacrifice_moves(board, side, legal)
	_sac_board = board
	_sac_side = side
	_sac_legal = legal
	var forced: Array = MangqiAiEval.priority_captures(board, side, legal)
	if not forced.is_empty():
		legal = forced

	var opp: MangqiPiece.ColorSide = _opp(side)
	var dark: int = MangqiAiEval.count_dark(board)
	var hang_before: int = _hanging_own_value(board, side)
	var gen_threat: bool = MangqiAiEval.own_general_threatened(board, side)
	var horse_v: int = V_HORSE
	var chariot_v: int = V_CHARIOT
	var soldier_v: int = scaled_piece_value(board, side, MangqiPiece.Type.SOLDIER)
	var last_soldier: bool = dead_soldiers(board, side) >= 4 and count_soldiers_on_board(board, side) > 0

	# Wipe-all terminal — take immediately.
	var wipe: Array = []
	for m in legal:
		if m.is_flip:
			continue
		var sim_w: MangqiBoard = MangqiAiEval.simulate_move(board, m, side)
		if sim_w.count_pieces(opp) == 0:
			wipe.append(m)
	if wipe.size() > 0:
		return _done(_pick(wipe))

	# DIFF5_AGGRO_V1（3）：絕境換最大 — 高於常規進攻
	if aggression >= 5:
		var legal_desper: Array = MangqiAiEval.filter_sacrifice_moves(
			board, side, _clip_legal(MangqiAiEval.legal_moves(board, side))
		)
		var desper: MangqiMove = _diff5_desperate_max_capture(board, side, legal_desper)
		if desper != null:
			return _done(desper)

	var min_net: int = _min_net_to_eat(eff, horse_v, soldier_v)
	var flip_pref: float = _early_flip_pref(eff)
	# DIFF5_AGGRO_V1（2）：第1–20 抬高翻子權重（純 DIFF5；handoff 已用 prefer_own_flip）
	if aggression >= 5 and moves_made < 20 and not (prefer_own_flip or omniscient):
		flip_pref = maxf(flip_pref, 0.62)
	var miss_rate: float = _miss_capture_rate(eff)
	var pressure_mode: int = _pressure_mode(eff)
	# DIFF5_AGGRO_V1（2）：早盤略抬壓制
	if aggression >= 5 and moves_made < 20 and pressure_mode < 3:
		pressure_mode = 3

	var defense: Array = []
	var safe_caps: Array = []
	var free_ok_caps: Array = []
	var even_caps: Array = []
	var reduce_caps: Array = []  # 任何可減對方棋數的吃（含博）
	var safe_quiet: Array = []
	var pressure_quiet: Array = []
	var flips: Array = []
	var unsafe_moves: Array = []
	var gamble_quiet: Array = []  # free landing quiets（博）
	var lead2_major_caps: Array = []  # lead≥2 可棄小子吃敵將／車
	var mutual_trade_caps: Array = []  # lead≥1 同歸於盡換車／換將（換後 lead≥1）
	var two_on_one_moves: Array = []  # lead≥1 推進 2打1（雙壓／封逃／逼近）
	var use_post_v8: bool = not sai_v8_legacy
	var has_two_on_one: bool = use_post_v8 and lead >= 1 and _has_two_on_one_pair(board, side)

	for m in legal:
		if m.is_flip:
			# Sai-handoff：硬禁翻仍沿用（moves_made=-1 略過步數翻對方硬禁；其餘硬禁守）
			if (omniscient or prefer_own_flip) and MangqiSaiAi.is_hard_banned_flip(board, m, side, -1, 0, 0):
				continue
			flips.append(m)
			continue
		var gain: int = _capture_gain(board, m)
		var net: int = _net_trade(board, m, side)
		var free: bool = MangqiAiEval.gives_free_capture(board, m, side)
		var sim2: MangqiBoard = MangqiAiEval.simulate_move(board, m, side)
		var hang_after: int = _hanging_own_value(sim2, side)
		var gen_ok: bool = not MangqiAiEval.own_general_threatened(sim2, side)
		var is_gen_cap: bool = MangqiAiEval.is_general_capture(board, m)
		var reduces: bool = (gain > 0 or m.is_capture) and sim2.count_pieces(opp) < board.count_pieces(opp)

		if gain > 0 or m.is_capture:
			# 將吃子後假貼敵將／走進卒口卻換不到 → 不當合格吃（Sai V8 legacy 關）
			if use_post_v8 and _incomplete_general_stick(board, m, side):
				unsafe_moves.append(m)
				continue
			if reduces:
				reduce_caps.append(m)
			var free_ok: bool = _free_landing_allowed(eff, free, net, gain, horse_v, chariot_v)
			var net_ok: bool = is_gen_cap or _net_ok(eff, net, min_net)
			var lead2_sac: bool = (
				lead >= 2
				and _is_enemy_major_capture(board, m, side)
				and _lead2_sac_minor_ok(board, m, side, last_soldier)
			)
			if lead2_sac:
				lead2_major_caps.append(m)
			var mutual_ok: bool = (
				use_post_v8
				and lead >= 1
				and _is_enemy_major_capture(board, m, side)
				and _mutual_trade_completes(board, m, side)
			)
			if mutual_ok:
				mutual_trade_caps.append(m)
			if free_ok and net_ok:
				if free:
					free_ok_caps.append(m)
				else:
					safe_caps.append(m)
			elif lead2_sac or mutual_ok:
				# lead≥2 棄小子／lead≥1 同歸於盡：強制進可選池
				even_caps.append(m)
			elif eff >= 4 and (net >= 0 or (eff >= 5 and net >= -soldier_v)):
				even_caps.append(m)
			elif lead >= 1 and reduces and net >= -soldier_v * 2:
				# major_lead：允許較寬博吃以減對方數
				even_caps.append(m)
			else:
				unsafe_moves.append(m)
			continue

		if hang_after < hang_before or (gen_threat and gen_ok):
			if not free:
				defense.append(m)
			elif hang_after + _mover_value(board, m) / 2 < hang_before:
				defense.append(m)
			else:
				unsafe_moves.append(m)
			continue

		# 長捉：禁會判負閑步；熱／將警禁延長安靜貼近（Sai V8 legacy 仍保留）
		if _chase_ban_quiet(board, m, side):
			unsafe_moves.append(m)
			continue

		# 同歸於盡須能換：禁將假貼敵將／走進敵明卒口卻換不到（Sai V8 legacy 關）
		if use_post_v8 and _incomplete_general_stick(board, m, side):
			unsafe_moves.append(m)
			continue

		# NO_UNPIN_MAJOR_GUARD（agr≥5）：閑步拆護→己明車／大子新被敵白吃則禁（逃將已在上方 defense 分流）
		if aggression >= 5 and _quiet_unpins_own_major(board, m, side):
			unsafe_moves.append(m)
			continue

		var advances_21: bool = has_two_on_one and _advances_two_on_one(board, m, side)
		if advances_21:
			two_on_one_moves.append(m)

		if not free:
			if pressure_mode > 0 and _is_pressure_step(board, m, side, opp):
				# lead≥1 有 2打1 可組時：單子閑貼降權，除非本步推進雙壓
				if has_two_on_one and not advances_21:
					safe_quiet.append(m)  # 降出 pressure 池
				else:
					pressure_quiet.append(m)
			else:
				safe_quiet.append(m)
		else:
			gamble_quiet.append(m)
			unsafe_moves.append(m)

	var all_caps: Array = []
	all_caps.append_array(safe_caps)
	all_caps.append_array(free_ok_caps)
	if eff >= 4 or lead >= 1:
		all_caps.append_array(even_caps)

	var big_caps: Array = []
	for m in all_caps:
		var nn: int = _net_trade(board, m, side)
		if MangqiAiEval.is_general_capture(board, m) or nn >= horse_v:
			big_caps.append(m)

	# 己明將被敵明卒鄰：解危（吃卒／走將）優先於翻／閑；換敵將的真博仍可先走（Sai V8 legacy 關）
	var gen_adj_sol: bool = use_post_v8 and _own_gen_adj_revealed_soldier(board, side)
	var resolve_adj_sol: Array = []
	if gen_adj_sol:
		resolve_adj_sol = _resolve_gen_adj_soldier_moves(board, side, legal)

	# major_lead≥1：同歸於盡換車／換將（換後 lead≥1）→ 高於逃跑／單子閑追（Sai V8 legacy 關）
	if use_post_v8 and lead >= 1 and mutual_trade_caps.size() > 0:
		var block_mutual := false
		if last_soldier and hang_before >= 9750:
			block_mutual = true
		elif gen_threat and not _mutual_includes_enemy_general(board, mutual_trade_caps, side):
			# 己將危且本池不是換敵將 → 先防；換敵將仍可走
			block_mutual = true
		if gen_adj_sol and resolve_adj_sol.size() > 0 and not _mutual_includes_enemy_general(board, mutual_trade_caps, side):
			# 將鄰卒：非換敵將的博先讓路給吃卒／走將
			block_mutual = true
		if not block_mutual:
			# 再濾：標 mutual 但模擬後無法真正換完者剔除
			var complete_mutual: Array = []
			for mm in mutual_trade_caps:
				if _mutual_trade_completes(board, mm, side):
					complete_mutual.append(mm)
			if complete_mutual.size() > 0:
				return _done(_pick_best_net(board, side, complete_mutual))

	# 將鄰明卒硬優先：吃卒或走將（優於 2打1 閑貼／翻／無關閑）
	if resolve_adj_sol.size() > 0:
		return _done(_pick(resolve_adj_sol))

	# major_lead≥2：棄小子殺敵將／車 → 優先於其餘合格吃與護小子防守
	if lead >= 2 and lead2_major_caps.size() > 0:
		var block_sac := false
		if last_soldier and hang_before >= 9750:
			block_sac = true  # 末兵危：仍護
		elif gen_threat:
			block_sac = true  # 己將級威脅：必要防
		if not block_sac:
			return _done(_pick_best_net(board, side, lead2_major_caps))

	# major_lead≥1：2打1 直接吃目標（非同歸池已處理）或推進雙壓／封逃
	if lead >= 1 and has_two_on_one:
		var eat_21: Array = _two_on_one_direct_caps(board, side, legal)
		if eat_21.size() > 0:
			return _done(_pick_best_net(board, side, eat_21))
		# 己將危時先走後續防守；無危才推雙壓閑步
		if two_on_one_moves.size() > 0 and not gen_threat:
			return _done(_pick_best_two_on_one(board, side, two_on_one_moves))

	# major_lead≥1：首要減對方棋數（優先安全／正淨交換）
	if lead >= 1 and reduce_caps.size() > 0:
		var prefer: Array = []
		for m in reduce_caps:
			var n2: int = _net_trade(board, m, side)
			var free2: bool = MangqiAiEval.gives_free_capture(board, m, side)
			if (not free2 and n2 > 0) or MangqiAiEval.is_general_capture(board, m):
				prefer.append(m)
		if prefer.size() > 0:
			return _done(_pick_best_net(board, side, prefer))
		# 無安全減數 → 博（接近等價／小負）
		var gambles: Array = []
		for m in reduce_caps:
			var n3: int = _net_trade(board, m, side)
			if n3 >= -soldier_v * (2 if lead >= 2 else 1):
				gambles.append(m)
		if gambles.size() > 0:
			return _done(_pick_best_net(board, side, gambles))

	# INTERRUPT_CHASE_INSTANT_CAP：agr≥5；不綁 lead — 安全立刻吃敵明大子／正淨交換，先於 V2 kill_pressure／pressure_quiet
	# （與 ANY_CAP 的 lead 閘分開：本條只打斷黏住／續追）
	if aggression >= 5 and not gen_threat:
		var instant_caps: Array = _interrupt_chase_instant_caps(board, side, all_caps)
		if instant_caps.size() > 0:
			return _done(_pick_best_net(board, side, instant_caps))

	# DIFF5_AGGRO_V2：moves≥20 且明棋領先 — 有利吃 ＞ 任一敵明子合法吃（含等值） ＞ 逼殺 ＞ 清暗翻 ＞ 車將推進 ＞ 有利兌
	# （絕境已在上方；禁長捉已濾；agr＜5／未領先／未滿20 不進此閘）
	if _diff5_aggro_v2_active(board, side) and not gen_threat:
		var fav_caps: Array = []
		for m in all_caps:
			if m == null:
				continue
			if MangqiAiEval.is_general_capture(board, m) or _net_trade(board, m, side) > 0:
				fav_caps.append(m)
		if fav_caps.size() > 0:
			return _done(_pick_best_net(board, side, fav_caps))
		# DIFF5_ANY_CAP_DURING_CHASE（擴充 EAT_CHARIOT）：任一己方棋合法吃敵明子（含等值兌 net≈0）優先於 kill_pressure／pressure_quiet
		var any_caps: Array = _diff5_aggro_v2_any_revealed_caps(board, side, all_caps)
		if any_caps.size() > 0:
			return _done(_pick_best_net(board, side, any_caps))
		# 逼殺：壓力閑步且落點威脅敵將／車
		var kill_p: Array = _diff5_aggro_v2_kill_pressure_moves(board, side, opp, pressure_quiet)
		if kill_p.size() > 0:
			return _done(_pick(kill_p))
		# 清暗翻：殘暗仍多則翻優於閑踱／等值兌
		if dark >= 4 and flips.size() > 0:
			return _done(_pick_flip(board, side, flips))
		# 車／將安全推進
		var maj_adv: Array = _diff5_major_advance_moves(board, side, opp, pressure_quiet, safe_quiet)
		if maj_adv.size() > 0:
			return _done(_pick_diff5_major_advance(board, side, maj_adv))
		# 有利／等值兌
		var even_ok: Array = []
		for m in all_caps:
			if m == null:
				continue
			if MangqiAiEval.is_general_capture(board, m) or _net_trade(board, m, side) >= 0:
				even_ok.append(m)
		if even_ok.size() > 0:
			return _done(_pick_best_net(board, side, even_ok))
		if pressure_quiet.size() > 0:
			return _done(_pick(pressure_quiet))

	# Defense priority by eff；末兵高優先護
	# lead≥2 有敵大子可吃時：不因護小子改防守（末兵／己將威脅除外）
	var def_needed: bool = hang_before > 0 or gen_threat
	if defense.size() > 0 and def_needed:
		var interrupt := false
		if last_soldier and hang_before >= 9750:
			interrupt = false  # 強制護末兵
		elif lead >= 2 and lead2_major_caps.size() > 0:
			# 有棄小子殺敵大子：中斷護小子；己將威脅則仍防
			interrupt = not gen_threat
		elif eff >= 5 and all_caps.size() > 0:
			interrupt = true
		elif eff == 4 and big_caps.size() > 0:
			interrupt = true
		if not interrupt:
			return _done(_pick(defense))

	# Early flip preference (dark >= 14)；有合格吃時不打斷；Sai-handoff 用己暗優先池
	# DIFF5_AGGRO_V1（2）：早盤暗≥10 也可偏翻
	var flip_dark_need: int = 10 if (aggression >= 5 and moves_made < 20) else 14
	if dark >= flip_dark_need and flips.size() > 0 and all_caps.is_empty() and _rng.randf() < flip_pref:
		return _done(_pick_flip(board, side, flips))

	var take_caps: bool = all_caps.size() > 0
	if take_caps and miss_rate > 0.0 and _rng.randf() < miss_rate:
		take_caps = false

	if take_caps:
		if eff == 4 and big_caps.size() > 0 and def_needed:
			return _done(_pick_best_net(board, side, big_caps))
		return _done(_pick_best_net(board, side, all_caps))

	# Quiet vs eat preference（1 最保 → 5 最進）
	if eff <= 2:
		if safe_quiet.size() > 0:
			return _done(_pick(safe_quiet))
		if flips.size() > 0:
			return _done(_pick(flips))
		if all_caps.size() > 0:
			return _done(_pick_best_net(board, side, all_caps))
	elif eff == 3:
		# 中間：合格吃優先，再壓制／安靜／翻；無 5 的博安靜
		if all_caps.size() > 0:
			return _done(_pick_best_net(board, side, all_caps))
		if pressure_quiet.size() > 0:
			return _done(_pick(pressure_quiet))
		if safe_quiet.size() > 0:
			return _done(_pick(safe_quiet))
		if flips.size() > 0:
			return _done(_pick(flips))
	elif eff == 4:
		if all_caps.size() > 0:
			return _done(_pick_best_net(board, side, all_caps))
		if pressure_quiet.size() > 0:
			return _done(_pick(pressure_quiet))
		if safe_quiet.size() > 0:
			return _done(_pick(safe_quiet))
		if flips.size() > 0:
			return _done(_pick(flips))
	else:  # 5（或 major_lead 抬到 5）
		if all_caps.size() > 0:
			return _done(_pick_best_net(board, side, all_caps))
		# Sai-handoff 覆寫閑／翻段：安全己翻 → 壓制 → 其他翻 → 安全閑步
		if prefer_own_flip:
			var own_safe: Array = _own_safe_flips(board, side, flips)
			var other_flips: Array = _other_flips(board, side, flips, own_safe)
			if dark >= 8:
				# 暗≥8：無合格吃時翻優於安全閑步；暗8–13 再 roll≥0.45 偏翻
				var want_flip: bool = dark >= 14 or pressure_quiet.is_empty() or _rng.randf() < 0.45
				if want_flip and own_safe.size() > 0:
					return _done(_pick_best_own_flip(board, side, own_safe))
				if pressure_quiet.size() > 0:
					return _done(_pick(pressure_quiet))
				if own_safe.size() > 0:
					return _done(_pick_best_own_flip(board, side, own_safe))
				if other_flips.size() > 0:
					return _done(_pick(other_flips))
				if safe_quiet.size() > 0:
					return _done(_pick(safe_quiet))
			else:
				# 暗＜8：吃／壓制優先；無接觸才翻
				if pressure_quiet.size() > 0:
					return _done(_pick(pressure_quiet))
				if own_safe.size() > 0:
					return _done(_pick_best_own_flip(board, side, own_safe))
				if safe_quiet.size() > 0:
					return _done(_pick(safe_quiet))
				if other_flips.size() > 0:
					return _done(_pick(other_flips))
			if lead >= 1 and gamble_quiet.size() > 0:
				return _done(_pick(gamble_quiet))
		else:
			# DIFF5_AGGRO_V2／V1：第21+ 優勢 — 清暗翻優於閑踱；壓力池內車／將推進
			if _diff5_aggro_v2_active(board, side) and dark >= 4 and flips.size() > 0:
				return _done(_pick_flip(board, side, flips))
			if (
				aggression >= 5
				and moves_made >= 20
				and _diff5_revealed_material_lead(board, side)
				and pressure_quiet.size() > 0
			):
				var maj_p: Array = _diff5_filter_major_movers(board, pressure_quiet)
				if maj_p.size() > 0:
					return _done(_pick_diff5_major_advance(board, side, maj_p))
			if pressure_quiet.size() > 0:
				return _done(_pick(pressure_quiet))
			var endgame: bool = dark <= 8 or board.count_pieces(side) + board.count_pieces(opp) <= 12
			if endgame and pressure_quiet.size() > 0:
				return _done(_pick(pressure_quiet))
			# DIFF5_AGGRO_V1（2）：早盤無壓制時翻優於純閑等
			if aggression >= 5 and moves_made < 20 and flips.size() > 0 and dark >= 8:
				return _done(_pick_flip(board, side, flips))
			# DIFF5_AGGRO_V2：領先殘暗仍翻優於純安全閑步
			if _diff5_aggro_v2_active(board, side) and flips.size() > 0 and dark >= 1:
				return _done(_pick_flip(board, side, flips))
			if safe_quiet.size() > 0:
				return _done(_pick(safe_quiet))
			if lead >= 1 and gamble_quiet.size() > 0:
				return _done(_pick(gamble_quiet))
			if flips.size() > 0:
				return _done(_pick(flips))

	if defense.size() > 0:
		return _done(_pick(defense))
	if pressure_quiet.size() > 0:
		return _done(_pick(pressure_quiet))
	if safe_quiet.size() > 0:
		return _done(_pick(safe_quiet))
	if lead >= 1 and gamble_quiet.size() > 0:
		return _done(_pick(gamble_quiet))
	if flips.size() > 0:
		return _done(_pick_flip(board, side, flips))
	if all_caps.size() > 0:
		return _done(_pick_best_net(board, side, all_caps))
	if even_caps.size() > 0:
		return _done(_pick_best_net(board, side, even_caps))
	if reduce_caps.size() > 0:
		return _done(_pick_best_net(board, side, reduce_caps))
	if unsafe_moves.size() > 0:
		return _done(_pick_best_net(board, side, unsafe_moves))
	return _done(_pick(legal))

func _done(move: MangqiMove) -> MangqiMove:
	moves_made += 1
	return MangqiAiEval.apply_sacrifice_gate(_sac_board, _sac_side, _sac_legal, move)

func _min_net_to_eat(eff: int, horse_v: int, soldier_v: int) -> int:
	match eff:
		1:
			return horse_v
		2, 3:
			return 1  # > 0
		4:
			return 0  # >= 0
		_:
			return -soldier_v

func _early_flip_pref(eff: int) -> float:
	# Sai-handoff：早盤暗≥14 翻偏好 ≥0.70（建議 0.75）；選單 DIFF5 仍走下方表
	if prefer_own_flip or omniscient:
		return 0.75
	match eff:
		1:
			return 0.85
		2:
			return 0.70
		3:
			return 0.55
		4:
			return 0.30
		_:
			return 0.10

func _miss_capture_rate(eff: int) -> float:
	match eff:
		1:
			return 0.35
		2:
			return 0.20
		3:
			return 0.08
		4:
			return 0.02
		_:
			return 0.0

func _pressure_mode(eff: int) -> int:
	match eff:
		1, 2:
			return 0
		3:
			return 1
		4:
			return 2
		_:
			return 3

func _free_landing_allowed(eff: int, free: bool, net: int, gain: int, horse_v: int, chariot_v: int) -> bool:
	if not free:
		return true
	match eff:
		1:
			return net >= chariot_v
		2:
			return net >= horse_v
		3:
			return net >= horse_v
		4:
			return net > 0
		_:
			return net >= 0 or gain > 0

func _net_ok(eff: int, net: int, min_net: int) -> bool:
	if eff == 2 or eff == 3:
		return net > 0
	return net >= min_net

func _is_pressure_step(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide, opp: MangqiPiece.ColorSide) -> bool:
	if move == null or move.is_flip or move.is_capture:
		return false
	var sim: MangqiBoard = MangqiAiEval.simulate_move(board, move, side)
	var landed: MangqiPiece = sim.get_piece(move.to_x, move.to_y)
	if landed == null or not landed.is_revealed:
		return false
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for d in 4:
		var tx: int = move.to_x + dx[d]
		var ty: int = move.to_y + dy[d]
		var t: MangqiPiece = sim.get_piece(tx, ty)
		if t == null or not t.is_on_board or not t.is_revealed:
			continue
		if t.color != opp:
			continue
		if MangqiCaptureRules.can_capture(landed, t):
			return true
	return false

func _pick_best_net(board: MangqiBoard, side: MangqiPiece.ColorSide, moves: Array) -> MangqiMove:
	var best: int = -2147483648
	var pool: Array = []
	for m in moves:
		var n: int = _net_trade(board, m, side)
		if MangqiAiEval.is_general_capture(board, m):
			n += 6000
		# 減對方數小加分（major_lead 語意）
		if m != null and (m.is_capture or _capture_gain(board, m) > 0):
			n += 5
		if n > best:
			best = n
			pool.clear()
			pool.append(m)
		elif n == best:
			pool.append(m)
	if pool.is_empty():
		return _pick(moves)
	return _pick(pool)

func _pick(list: Array) -> MangqiMove:
	return list[_rng.randi_range(0, list.size() - 1)]

## Sai-handoff 翻池：優先安全己暗，再有用對方暗，其餘。
func _pick_flip(board: MangqiBoard, side: MangqiPiece.ColorSide, flips: Array) -> MangqiMove:
	if flips.is_empty():
		return null
	if not (omniscient or prefer_own_flip):
		return _pick(flips)
	var own_safe: Array = _own_safe_flips(board, side, flips)
	if own_safe.size() > 0:
		return _pick_best_own_flip(board, side, own_safe)
	var useful_opp: Array = _useful_opp_flips(board, side, flips)
	if useful_opp.size() > 0:
		return _pick(useful_opp)
	return _pick(flips)

func _own_safe_flips(board: MangqiBoard, side: MangqiPiece.ColorSide, flips: Array) -> Array:
	var out: Array = []
	if not (omniscient or prefer_own_flip):
		return out
	for m in flips:
		if m == null or not m.is_flip:
			continue
		var p: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if p == null or not p.is_on_board or p.is_revealed:
			continue
		if p.color != side:
			continue
		# 翻後立刻被吃 → 禁（硬禁）
		if MangqiSaiAi.forbids_flip_own_dark_if_immediately_eaten(board, m.from_x, m.from_y, side):
			continue
		out.append(m)
	return out

func _other_flips(board: MangqiBoard, side: MangqiPiece.ColorSide, flips: Array, own_safe: Array) -> Array:
	var own_set: Dictionary = {}
	for m in own_safe:
		if m != null:
			own_set["%d,%d" % [m.from_x, m.from_y]] = true
	var out: Array = []
	for m in flips:
		if m == null:
			continue
		var key: String = "%d,%d" % [m.from_x, m.from_y]
		if own_set.has(key):
			continue
		out.append(m)
	return out

## 己暗評分：將／車／馬／炮優先（全知）。
func _own_flip_score(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> int:
	var p: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if p == null:
		return 0
	match p.type:
		MangqiPiece.Type.GENERAL:
			return 1000
		MangqiPiece.Type.CHARIOT:
			return 900
		MangqiPiece.Type.HORSE:
			return 700
		MangqiPiece.Type.CANNON:
			return 600
		MangqiPiece.Type.SOLDIER:
			return 200
		MangqiPiece.Type.ADVISOR:
			return 100
		MangqiPiece.Type.ELEPHANT:
			return 80
		_:
			return 1

func _pick_best_own_flip(board: MangqiBoard, side: MangqiPiece.ColorSide, own_safe: Array) -> MangqiMove:
	var best: int = -2147483648
	var pool: Array = []
	for m in own_safe:
		var sc: int = _own_flip_score(board, m, side)
		if sc > best:
			best = sc
			pool.clear()
			pool.append(m)
		elif sc == best:
			pool.append(m)
	if pool.is_empty():
		return _pick(own_safe)
	return _pick(pool)

## 對方暗：翻後可被己明子立刻吃掉（淨交換合格）或可解掛。
func _useful_opp_flips(board: MangqiBoard, side: MangqiPiece.ColorSide, flips: Array) -> Array:
	var out: Array = []
	if not (omniscient or prefer_own_flip):
		return out
	var hang_before: int = _hanging_own_value(board, side)
	for m in flips:
		if m == null or not m.is_flip:
			continue
		var p: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if p == null or not p.is_on_board or p.is_revealed:
			continue
		if p.color == side:
			continue
		var sim: MangqiBoard = MangqiAiEval.simulate_move(board, m, side)
		var hang_after: int = _hanging_own_value(sim, side)
		if hang_after < hang_before:
			out.append(m)
			continue
		# 翻後己明子可否立刻吃該格
		if _can_own_capture_cell_now(sim, m.from_x, m.from_y, side):
			var gain: int = scaled_piece_value(sim, p.color, p.type)
			# 粗略：吃完落地不被反咬則視為合格
			var cap_moves: Array = MangqiAiEval.legal_moves(sim, side)
			for cm in cap_moves:
				if cm == null or cm.is_flip:
					continue
				if int(cm.to_x) == int(m.from_x) and int(cm.to_y) == int(m.from_y):
					var net: int = _net_trade(sim, cm, side)
					if net >= 0 or gain >= V_HORSE:
						out.append(m)
						break
	return out


## 吃對方明將／明車？
static func _is_enemy_major_capture(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if move == null or move.is_flip:
		return false
	var t: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	if t == null or not t.is_on_board or not t.is_revealed:
		return false
	if t.color == side:
		return false
	return t.type == MangqiPiece.Type.GENERAL or t.type == MangqiPiece.Type.CHARIOT

## lead≥2 棄小子殺敵大子：禁送己將／己車／末兵；士象非末兵可棄。
func _lead2_sac_minor_ok(
	board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide, last_soldier: bool
) -> bool:
	if not _is_enemy_major_capture(board, move, side):
		return false
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover == null or not mover.is_on_board or not mover.is_revealed:
		return false
	var free: bool = MangqiAiEval.gives_free_capture(board, move, side)
	if not free:
		return true  # 安全吃敵大子一律可
	# 落地被反吃＝棄子：禁止棄己將／己車／末兵
	if mover.type == MangqiPiece.Type.GENERAL or mover.type == MangqiPiece.Type.CHARIOT:
		return false
	if mover.type == MangqiPiece.Type.SOLDIER and last_soldier:
		return false
	return true

func _can_own_capture_cell_now(board: MangqiBoard, x: int, y: int, side: MangqiPiece.ColorSide) -> bool:
	var target: MangqiPiece = board.get_piece(x, y)
	if target == null or not target.is_on_board:
		return false
	var moves: Array = MangqiAiEval.legal_moves(board, side)
	for m in moves:
		if m == null or m.is_flip:
			continue
		if int(m.to_x) == x and int(m.to_y) == y:
			return true
	return false


## --- major_lead≥1：2打1／同歸於盡／長捉（AI_PATCH_MAJOR_LEAD_TWO_ON_ONE） ---

func _chase_would_lose(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if chase_ref == null or move == null:
		return false
	var p: Dictionary = chase_ref.preview_observe(board, move, int(side))
	return bool(p.get("would_lose", false))

func _chase_would_warn(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if chase_ref == null or move == null:
		return false
	var p: Dictionary = chase_ref.preview_observe(board, move, int(side))
	return bool(p.get("warned", false))

func _chase_is_hot(side: MangqiPiece.ColorSide) -> bool:
	if chase_ref == null:
		return false
	if chase_ref.warning_count >= 1 and chase_ref.current_pursuit_side == int(side):
		return true
	var hot_streak: int = MangqiChaseDelay.PURSUIT_STEPS_BEFORE_WARNING - 2
	if chase_ref.pursuit_streak >= hot_streak and chase_ref.current_pursuit_side == int(side):
		return true
	return false

func _chase_near_warn(side: MangqiPiece.ColorSide) -> bool:
	if chase_ref == null:
		return false
	if chase_ref.current_pursuit_side != int(side):
		return false
	var s: int = chase_ref.pursuit_streak
	var mod: int = s % MangqiChaseDelay.PURSUIT_STEPS_BEFORE_WARNING
	return s > 0 and mod >= MangqiChaseDelay.PURSUIT_STEPS_BEFORE_WARNING - 2

func _move_extends_chase(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if move == null or move.is_flip or move.is_capture:
		return false
	if chase_ref == null:
		return _lands_adjacent_enemy(board, move, side)
	if chase_ref.current_pursuit_side != int(side):
		return _lands_adjacent_enemy(board, move, side)
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover == null:
		return false
	if chase_ref.current_pursuit_chaser_id >= 0 and mover.id != chase_ref.current_pursuit_chaser_id:
		return false
	return _lands_adjacent_enemy(board, move, side)

func _lands_adjacent_enemy(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	var opp: MangqiPiece.ColorSide = _opp(side)
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for d in 4:
		var nx: int = move.to_x + dx[d]
		var ny: int = move.to_y + dy[d]
		if not board.is_in_bounds(nx, ny):
			continue
		var n: MangqiPiece = board.get_piece(nx, ny)
		if n != null and n.is_on_board and n.is_revealed and n.color == opp:
			return true
	return false

## 禁選：會判負的非吃閑步；熱／將警禁延長安靜貼近。
## DIFF5_AGGRO_V2：僅在 agr≥5∧moves≥20∧明棋領先 時，警告≥1 後禁續貼同一目標（可換目標／改手段）。
func _chase_ban_quiet(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if move == null or move.is_flip or move.is_capture:
		return false
	if chase_ref == null:
		return false
	if _chase_would_lose(board, move, side):
		return true
	# AGGRO_V2 warn-once（gated）：警告後禁同目標安靜續貼；不套 broad hot，以便改捉
	if (
		_diff5_aggro_v2_active(board, side)
		and chase_ref.warning_count >= 1
		and chase_ref.current_pursuit_side == int(side)
	):
		if _diff5_aggro_v2_sticks_to_pursuit_target(board, move, side):
			return true
		return false
	if (_chase_is_hot(side) or _chase_near_warn(side)) and _move_extends_chase(board, move, side):
		return true
	return false

## 吃敵大子後假設落點被反吃，major_lead 是否仍 ≥1；且目標必須已被吃掉。
func _mutual_trade_keeps_lead(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	return _mutual_trade_completes(board, move, side)

## 同歸於盡「能換」：本手吃掉目標敵將／車，反吃後 major_lead≥1；否則不算博。
func _mutual_trade_completes(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if move == null or move.is_flip:
		return false
	if not _is_enemy_major_capture(board, move, side):
		return false
	var target_before: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	if target_before == null or not target_before.is_revealed:
		return false
	var tgt_type: MangqiPiece.Type = target_before.type
	# 必須會被反吃才算同歸於盡；安全吃另池處理
	if not MangqiAiEval.gives_free_capture(board, move, side):
		return false
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover == null or not mover.is_revealed:
		return false
	var sim: MangqiBoard = MangqiAiEval.simulate_move(board, move, side)
	# 目標必須已不在（被本手吃掉）；落點應為己子
	var landed: MangqiPiece = sim.get_piece(move.to_x, move.to_y)
	if landed == null or not landed.is_on_board or landed.color != side:
		return false  # 標 mutual 但目標仍在／未換到
	if landed.type == tgt_type and landed.color != side:
		return false
	# 落點被攻 → 移除己方落子模擬反吃
	if MangqiAiEval.is_under_attack(sim, move.to_x, move.to_y, side):
		landed.is_on_board = false
		sim.set_piece(move.to_x, move.to_y, null)
	else:
		# 宣稱同歸卻反吃不到 → 非本函式語意
		return false
	var lead_after: int = major_lead(sim, side)
	return lead_after >= 1

func _mutual_includes_enemy_general(board: MangqiBoard, moves: Array, side: MangqiPiece.ColorSide) -> bool:
	for m in moves:
		if m == null:
			continue
		var t: MangqiPiece = board.get_piece(m.to_x, m.to_y)
		if t != null and t.is_revealed and t.color != side and t.type == MangqiPiece.Type.GENERAL:
			return true
	return false

## --- 同歸於盡須能換＋將鄰卒解危（AI_PATCH_MUTUAL_TRADE_MUST_COMPLETE） ---

## 己明將是否與敵明卒正交相鄰（卒可吃將）。
func _own_gen_adj_revealed_soldier(board: MangqiBoard, side: MangqiPiece.ColorSide) -> bool:
	var opp: MangqiPiece.ColorSide = _opp(side)
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed:
				continue
			if p.color != side or p.type != MangqiPiece.Type.GENERAL:
				continue
			for d in 4:
				var sx: int = x + dx[d]
				var sy: int = y + dy[d]
				if not board.is_in_bounds(sx, sy):
					continue
				var sp: MangqiPiece = board.get_piece(sx, sy)
				if sp == null or not sp.is_on_board or not sp.is_revealed:
					continue
				if sp.color == opp and sp.type == MangqiPiece.Type.SOLDIER and MangqiCaptureRules.can_capture(sp, p):
					return true
	return false

## 解危著：他子吃威脅卒（優先）或走該將；供將鄰卒硬優先。
func _resolve_gen_adj_soldier_moves(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> Array:
	var opp: MangqiPiece.ColorSide = _opp(side)
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	var gen_cells: Array = []
	var soldiers: Array = []
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed:
				continue
			if p.color != side or p.type != MangqiPiece.Type.GENERAL:
				continue
			var threatened := false
			for d in 4:
				var sx: int = x + dx[d]
				var sy: int = y + dy[d]
				if not board.is_in_bounds(sx, sy):
					continue
				var sp: MangqiPiece = board.get_piece(sx, sy)
				if sp == null or not sp.is_on_board or not sp.is_revealed:
					continue
				if sp.color == opp and sp.type == MangqiPiece.Type.SOLDIER and MangqiCaptureRules.can_capture(sp, p):
					threatened = true
					var key := Vector2i(sx, sy)
					if not soldiers.has(key):
						soldiers.append(key)
			if threatened:
				gen_cells.append(Vector2i(x, y))
	if gen_cells.is_empty():
		return []
	var eat: Array = []
	var safe_esc: Array = []
	var any_esc: Array = []
	for m in legal:
		if m == null or m.is_flip:
			continue
		var hits_sol := false
		for sc in soldiers:
			if int(m.to_x) == sc.x and int(m.to_y) == sc.y:
				hits_sol = true
				break
		if hits_sol:
			var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
			if mover == null or mover.type == MangqiPiece.Type.GENERAL:
				continue  # 將不能吃卒
			var net: int = _net_trade(board, m, side)
			if net < 0:
				continue
			eat.append(m)
			continue
		var from_gen := false
		for gc in gen_cells:
			if int(m.from_x) == gc.x and int(m.from_y) == gc.y:
				from_gen = true
				break
		if not from_gen:
			continue
		# 走將：勿走進另一敵明卒口／假貼敵將卻吃不回
		if _incomplete_general_stick(board, m, side):
			continue
		any_esc.append(m)
		var sim: MangqiBoard = MangqiAiEval.simulate_move(board, m, side)
		if not MangqiAiEval.is_under_attack(sim, m.to_x, m.to_y, side):
			safe_esc.append(m)
	if eat.size() > 0:
		return eat
	if safe_esc.size() > 0:
		return safe_esc
	return any_esc

## 將安靜貼：貼敵將卻 1–2 ply 吃不回，或走進敵明卒口卻換不到 → 不完整（應禁）。
func _incomplete_general_stick(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if move == null or move.is_flip:
		return false
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover == null or not mover.is_revealed or mover.type != MangqiPiece.Type.GENERAL:
		return false
	# 本手已吃掉敵將／敵車且能換完 → 非假貼
	if move.is_capture or _capture_gain(board, move) > 0:
		if _is_enemy_major_capture(board, move, side):
			if MangqiAiEval.gives_free_capture(board, move, side):
				return not _mutual_trade_completes(board, move, side)
			return false  # 安全吃大子 OK
		# 吃非大子卻落地貼危：仍檢查落地鄰
	var opp: MangqiPiece.ColorSide = _opp(side)
	var sim: MangqiBoard = MangqiAiEval.simulate_move(board, move, side)
	var landed: MangqiPiece = sim.get_piece(move.to_x, move.to_y)
	if landed == null or not landed.is_on_board:
		return false
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	var stuck_gen := false
	var stuck_sol := false
	var enemy_gen_pos: Vector2i = Vector2i(-1, -1)
	var enemy_sol_pos: Vector2i = Vector2i(-1, -1)
	for d in 4:
		var nx: int = move.to_x + dx[d]
		var ny: int = move.to_y + dy[d]
		if not sim.is_in_bounds(nx, ny):
			continue
		var n: MangqiPiece = sim.get_piece(nx, ny)
		if n == null or not n.is_on_board or not n.is_revealed or n.color != opp:
			continue
		if n.type == MangqiPiece.Type.GENERAL:
			# 己將貼敵將：須下步能吃回且換後 lead≥1
			stuck_gen = true
			enemy_gen_pos = Vector2i(nx, ny)
		elif n.type == MangqiPiece.Type.SOLDIER and MangqiCaptureRules.can_capture(n, landed):
			stuck_sol = true
			enemy_sol_pos = Vector2i(nx, ny)
	if not stuck_gen and not stuck_sol:
		return false
	# 1–2 ply：下步能否吃掉目標敵將，或吃掉威脅卒／敵將且 lead 仍優
	if stuck_gen:
		# 對方先手：不能只靠剛貼之將下步自吃；須他子（卒／車等）已能吃敵將且換後 lead≥1
		if not _can_capture_cell_by_other_keeping_lead(
			sim, side, enemy_gen_pos.x, enemy_gen_pos.y, move.to_x, move.to_y
		):
			return true  # 貼了卻吃不回
	if stuck_sol:
		# 除非下步必吃掉該卒或敵將且換後仍優（他子；非剛走進卒口的將）
		var sol_ok: bool = _can_capture_soldier_safe(sim, side, enemy_sol_pos.x, enemy_sol_pos.y)
		var gen_ok: bool = _can_capture_any_enemy_general_by_other_keeping_lead(
			sim, side, move.to_x, move.to_y
		)
		if not sol_ok and not gen_ok:
			return true
	return false

## 下步能否吃指定格之敵大子，且若被反吃後 lead≥1（或安全吃）。
func _can_capture_cell_keeping_lead(board: MangqiBoard, side: MangqiPiece.ColorSide, tx: int, ty: int) -> bool:
	return _can_capture_cell_by_other_keeping_lead(board, side, tx, ty, -1, -1)

## 同上，但排除 (ex,ey) 上的己子（通常＝剛貼之將，對方先手會先吃掉它）。
func _can_capture_cell_by_other_keeping_lead(
	board: MangqiBoard, side: MangqiPiece.ColorSide, tx: int, ty: int, ex: int, ey: int
) -> bool:
	var t: MangqiPiece = board.get_piece(tx, ty)
	if t == null or not t.is_on_board or not t.is_revealed or t.color == side:
		return false
	if t.type != MangqiPiece.Type.GENERAL and t.type != MangqiPiece.Type.CHARIOT:
		return false
	var moves: Array = MangqiAiEval.legal_moves(board, side)
	for m in moves:
		if m == null or m.is_flip:
			continue
		if int(m.to_x) != tx or int(m.to_y) != ty:
			continue
		if ex >= 0 and int(m.from_x) == ex and int(m.from_y) == ey:
			continue  # 排除剛貼之將自吃
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if mover == null:
			continue
		if not MangqiCaptureRules.can_capture(mover, t):
			continue
		if MangqiAiEval.gives_free_capture(board, m, side):
			if _mutual_trade_completes(board, m, side):
				return true
		else:
			var sim2: MangqiBoard = MangqiAiEval.simulate_move(board, m, side)
			if major_lead(sim2, side) >= 1:
				return true
	return false

func _can_capture_soldier_safe(board: MangqiBoard, side: MangqiPiece.ColorSide, sx: int, sy: int) -> bool:
	var t: MangqiPiece = board.get_piece(sx, sy)
	if t == null or not t.is_on_board or t.type != MangqiPiece.Type.SOLDIER:
		return false
	var moves: Array = MangqiAiEval.legal_moves(board, side)
	for m in moves:
		if m == null or m.is_flip:
			continue
		if int(m.to_x) != sx or int(m.to_y) != sy:
			continue
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if mover == null or mover.type == MangqiPiece.Type.GENERAL:
			continue
		if not MangqiCaptureRules.can_capture(mover, t):
			continue
		if _net_trade(board, m, side) >= 0:
			return true
	return false

func _can_capture_any_enemy_general_keeping_lead(board: MangqiBoard, side: MangqiPiece.ColorSide) -> bool:
	return _can_capture_any_enemy_general_by_other_keeping_lead(board, side, -1, -1)

func _can_capture_any_enemy_general_by_other_keeping_lead(
	board: MangqiBoard, side: MangqiPiece.ColorSide, ex: int, ey: int
) -> bool:
	var opp: MangqiPiece.ColorSide = _opp(side)
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed:
				continue
			if p.color == opp and p.type == MangqiPiece.Type.GENERAL:
				if _can_capture_cell_by_other_keeping_lead(board, side, x, y, ex, ey):
					return true
	return false

## 盤上是否存在可組的 2打1（將+卒→敵將／將+車→敵車／雙車→敵車）。
func _has_two_on_one_pair(board: MangqiBoard, side: MangqiPiece.ColorSide) -> bool:
	return not _list_two_on_one_targets(board, side).is_empty()

func _list_two_on_one_targets(board: MangqiBoard, side: MangqiPiece.ColorSide) -> Array:
	## 回傳 [{tx,ty, kind, attackers:[{x,y,type}...]} ...]；kind: gen_sol / gen_ch / ch_ch
	var out: Array = []
	var opp: MangqiPiece.ColorSide = _opp(side)
	var own_gen: Array = []
	var own_ch: Array = []
	var own_sol: Array = []
	var enemy_gen: Array = []
	var enemy_ch: Array = []
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed:
				continue
			if p.color == side:
				if p.type == MangqiPiece.Type.GENERAL:
					own_gen.append(Vector2i(x, y))
				elif p.type == MangqiPiece.Type.CHARIOT:
					own_ch.append(Vector2i(x, y))
				elif p.type == MangqiPiece.Type.SOLDIER:
					own_sol.append(Vector2i(x, y))
			elif p.color == opp:
				if p.type == MangqiPiece.Type.GENERAL:
					enemy_gen.append(Vector2i(x, y))
				elif p.type == MangqiPiece.Type.CHARIOT:
					enemy_ch.append(Vector2i(x, y))
	# 1) 將＋卒 → 敵將
	if own_gen.size() > 0 and own_sol.size() > 0:
		for eg in enemy_gen:
			var atk: Array = []
			for g in own_gen:
				atk.append({"x": g.x, "y": g.y, "type": MangqiPiece.Type.GENERAL})
			for s in own_sol:
				atk.append({"x": s.x, "y": s.y, "type": MangqiPiece.Type.SOLDIER})
			out.append({"tx": eg.x, "ty": eg.y, "kind": "gen_sol", "attackers": atk})
	# 2) 將＋車 → 敵車
	if own_gen.size() > 0 and own_ch.size() > 0:
		for ec in enemy_ch:
			var atk2: Array = []
			for g2 in own_gen:
				atk2.append({"x": g2.x, "y": g2.y, "type": MangqiPiece.Type.GENERAL})
			for c in own_ch:
				atk2.append({"x": c.x, "y": c.y, "type": MangqiPiece.Type.CHARIOT})
			out.append({"tx": ec.x, "ty": ec.y, "kind": "gen_ch", "attackers": atk2})
	# 3) 雙車 → 敵車
	if own_ch.size() >= 2:
		for ec2 in enemy_ch:
			var atk3: Array = []
			for c2 in own_ch:
				atk3.append({"x": c2.x, "y": c2.y, "type": MangqiPiece.Type.CHARIOT})
			out.append({"tx": ec2.x, "ty": ec2.y, "kind": "ch_ch", "attackers": atk3})
	return out

func _two_on_one_direct_caps(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> Array:
	var targets: Array = _list_two_on_one_targets(board, side)
	if targets.is_empty():
		return []
	var tset: Dictionary = {}
	for t in targets:
		tset["%d,%d" % [int(t["tx"]), int(t["ty"])]] = true
	var out: Array = []
	for m in legal:
		if m == null or m.is_flip:
			continue
		var key: String = "%d,%d" % [m.to_x, m.to_y]
		if not tset.has(key):
			continue
		if not _is_enemy_major_capture(board, m, side):
			continue
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if mover == null:
			continue
		var free: bool = MangqiAiEval.gives_free_capture(board, m, side)
		if free and not _mutual_trade_completes(board, m, side):
			# 換不到／換後 lead≤0：不進此池（除非 lead2 棄小子另池）
			var last_sol: bool = dead_soldiers(board, side) >= 4 and count_soldiers_on_board(board, side) > 0
			if not (major_lead(board, side) >= 2 and _lead2_sac_minor_ok(board, m, side, last_sol)):
				continue
		# 將假貼式送吃（非真換）已由 completes 擋
		out.append(m)
	return out

## 安靜步是否推進某一 2打1：第二子進可吃／正交相鄰雙壓，或封逃／逼近。
func _advances_two_on_one(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if move == null or move.is_flip:
		return false
	var plans: Array = _list_two_on_one_targets(board, side)
	if plans.is_empty():
		return false
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover == null or not mover.is_revealed or mover.color != side:
		return false
	for plan in plans:
		var tx: int = int(plan["tx"])
		var ty: int = int(plan["ty"])
		var kind: String = str(plan["kind"])
		var attackers: Array = plan["attackers"]
		var is_atk := false
		for a in attackers:
			if int(a["x"]) == move.from_x and int(a["y"]) == move.from_y:
				is_atk = true
				break
		if not is_atk:
			continue
		var before_adj: bool = MangqiBoard.are_adjacent(move.from_x, move.from_y, tx, ty)
		var after_adj: bool = MangqiBoard.are_adjacent(move.to_x, move.to_y, tx, ty)
		# 進入正交相鄰＝形成／維持雙壓一腿
		if after_adj and not before_adj:
			return true
		# 封逃格
		var esc0: int = _enemy_escape_count(board, tx, ty)
		var sim: MangqiBoard = MangqiAiEval.simulate_move(board, move, side)
		var esc1: int = _enemy_escape_count(sim, tx, ty)
		if esc1 < esc0:
			return true
		# 逼近
		var before_dist: int = absi(move.from_x - tx) + absi(move.from_y - ty)
		var after_dist: int = absi(move.to_x - tx) + absi(move.to_y - ty)
		if after_dist < before_dist:
			return true
	return false

func _enemy_escape_count(board: MangqiBoard, tx: int, ty: int) -> int:
	var n: int = 0
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for d in 4:
		var nx: int = tx + dx[d]
		var ny: int = ty + dy[d]
		if not board.is_in_bounds(nx, ny):
			continue
		var cell: MangqiPiece = board.get_piece(nx, ny)
		if cell != null and cell.is_on_board:
			continue
		n += 1
	return n

func _pick_best_two_on_one(board: MangqiBoard, side: MangqiPiece.ColorSide, moves: Array) -> MangqiMove:
	var best: int = -2147483648
	var pool: Array = []
	for m in moves:
		var sc: int = _two_on_one_score(board, m, side)
		if sc > best:
			best = sc
			pool.clear()
			pool.append(m)
		elif sc == best:
			pool.append(m)
	if pool.is_empty():
		return _pick(moves)
	return _pick(pool)

func _two_on_one_score(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> int:
	var sc: int = 0
	var plans: Array = _list_two_on_one_targets(board, side)
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	for plan in plans:
		var tx: int = int(plan["tx"])
		var ty: int = int(plan["ty"])
		var kind: String = str(plan["kind"])
		var is_atk := false
		for a in plan["attackers"]:
			if int(a["x"]) == move.from_x and int(a["y"]) == move.from_y:
				is_atk = true
				break
		if not is_atk:
			continue
		var before_adj: bool = MangqiBoard.are_adjacent(move.from_x, move.from_y, tx, ty)
		var after_adj: bool = MangqiBoard.are_adjacent(move.to_x, move.to_y, tx, ty)
		if after_adj and not before_adj:
			sc += 500
			if kind == "gen_sol" and mover != null and mover.type == MangqiPiece.Type.SOLDIER:
				sc += 80
		var esc0: int = _enemy_escape_count(board, tx, ty)
		var sim: MangqiBoard = MangqiAiEval.simulate_move(board, move, side)
		var esc1: int = _enemy_escape_count(sim, tx, ty)
		if esc1 < esc0:
			sc += 400 + (esc0 - esc1) * 50
			if kind == "gen_sol" and mover != null and mover.type == MangqiPiece.Type.GENERAL:
				sc += 60
		var before_dist: int = absi(move.from_x - tx) + absi(move.from_y - ty)
		var after_dist: int = absi(move.to_x - tx) + absi(move.to_y - ty)
		if after_dist < before_dist:
			sc += 100 * (before_dist - after_dist)
		if kind == "gen_sol":
			sc += 30
		elif kind == "gen_ch":
			sc += 20
		else:
			sc += 10
	return sc

## --- NO_UNPIN_MAJOR_GUARD（agr≥5；超Sai／難5） ---
## 大子：將／車／馬／炮（明子）。閑步後相對走前「新變成敵可白吃」（可吃且吃後敵子不被我反咬）。

func _is_own_major_type(t: MangqiPiece.Type) -> bool:
	return (
		t == MangqiPiece.Type.GENERAL
		or t == MangqiPiece.Type.CHARIOT
		or t == MangqiPiece.Type.HORSE
		or t == MangqiPiece.Type.CANNON
	)

## 該格己明子是否可被敵合法吃，且吃後敵子不被我方反咬（白吃／無足夠護衛）
func _cell_freely_capturable_by_enemy(board: MangqiBoard, side: MangqiPiece.ColorSide, x: int, y: int) -> bool:
	var target: MangqiPiece = board.get_piece(x, y)
	if target == null or not target.is_on_board or not target.is_revealed or target.color != side:
		return false
	var opp: MangqiPiece.ColorSide = _opp(side)
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for d in 4:
		var ax: int = x + dx[d]
		var ay: int = y + dy[d]
		if not board.is_in_bounds(ax, ay):
			continue
		var atk: MangqiPiece = board.get_piece(ax, ay)
		if atk == null or not atk.is_on_board or not atk.is_revealed or atk.color != opp:
			continue
		if not MangqiCaptureRules.can_capture(atk, target):
			continue
		var sim: MangqiBoard = board.clone()
		var cap := MangqiMove.new(ax, ay, x, y, false, true)
		sim.apply_move(cap)
		# 吃後敵子在 (x,y)；若我不反咬 → 白吃
		if not MangqiAiEval.is_under_attack(sim, x, y, opp):
			return true
	return false

## 閑步是否讓某顆「未動」的己明大子新變成敵白吃（拆護／ unpin）
func _quiet_unpins_own_major(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if move == null or move.is_flip:
		return false
	# 吃子／有俘獲語意：不走本閘（淨吃／INTERRUPT／ANY_CAP 保留）
	if move.is_capture:
		return false
	var dest: MangqiPiece = board.get_piece(move.to_x, move.to_y)
	if dest != null and dest.is_on_board and dest.is_revealed and dest.color != side:
		return false
	var sim: MangqiBoard = MangqiAiEval.simulate_move(board, move, side)
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			# 落點自身送吃由 gives_free_capture 處理；此處只查「留守大子」新懸空
			if int(move.to_x) == x and int(move.to_y) == y:
				continue
			var p: MangqiPiece = sim.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed or p.color != side:
				continue
			if not _is_own_major_type(p.type):
				continue
			var before_p: MangqiPiece = board.get_piece(x, y)
			if before_p == null or before_p.id != p.id:
				continue
			if not _cell_freely_capturable_by_enemy(sim, side, x, y):
				continue
			if _cell_freely_capturable_by_enemy(board, side, x, y):
				continue  # 走前已白吃 → 非「新」懸空
			return true
	return false

## --- INTERRUPT_CHASE_INSTANT_CAP（agr≥5；不綁 lead） ---
## 安全立刻可吃：敵明大子（將／車，net≥0）或正淨交換（net>0）或吃將。
func _interrupt_chase_instant_caps(
	board: MangqiBoard, side: MangqiPiece.ColorSide, all_caps: Array
) -> Array:
	var out: Array = []
	for m in all_caps:
		if m == null or m.is_flip:
			continue
		var t: MangqiPiece = board.get_piece(m.to_x, m.to_y)
		if t == null or not t.is_on_board or not t.is_revealed:
			continue
		if t.color == side:
			continue
		var is_gen: bool = MangqiAiEval.is_general_capture(board, m)
		var is_major: bool = (
			t.type == MangqiPiece.Type.GENERAL or t.type == MangqiPiece.Type.CHARIOT
		)
		var net: int = _net_trade(board, m, side)
		if not (is_gen or net > 0 or (is_major and net >= 0)):
			continue
		# 安全：送吃且非吃將／非正淨則跳過（all_caps 多半已濾；雙保險）
		if MangqiAiEval.gives_free_capture(board, m, side) and not is_gen and net <= 0:
			continue
		out.append(m)
	return out

## --- DIFF5_AGGRO_V2（agr≥5 ∧ moves≥20 ∧ 明棋領先） ---

func _diff5_aggro_v2_active(board: MangqiBoard, side: MangqiPiece.ColorSide) -> bool:
	return aggression >= 5 and moves_made >= 20 and _diff5_revealed_material_lead(board, side)

## 落點四鄰是否為 chase 當前追段目標（warn-once 同目標續貼）
func _diff5_aggro_v2_sticks_to_pursuit_target(
	board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide
) -> bool:
	if chase_ref == null or move == null or move.is_flip or move.is_capture:
		return false
	if chase_ref.current_pursuit_side != int(side):
		return false
	var tid: int = chase_ref.current_pursuit_target_id
	if tid < 0:
		return false
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover == null or not mover.is_on_board or not mover.is_revealed:
		return false
	if chase_ref.current_pursuit_chaser_id >= 0 and mover.id != chase_ref.current_pursuit_chaser_id:
		return false
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for d in 4:
		var nx: int = move.to_x + dx[d]
		var ny: int = move.to_y + dy[d]
		if not board.is_in_bounds(nx, ny):
			continue
		var n: MangqiPiece = board.get_piece(nx, ny)
		if n != null and n.is_on_board and n.is_revealed and n.id == tid:
			return true
	return false

## 合法吃任一敵明子（來自 all_caps；含 net≈0 等值兌；白吃 net>0 已在 fav_caps；已被必輸／不合格過濾擋掉者不在池內）
## DIFF5_ANY_CAP_DURING_CHASE：不限車、不限追的那顆子——旁車／旁馬／旁卒等凡能吃到敵明子都可。
func _diff5_aggro_v2_any_revealed_caps(
	board: MangqiBoard, side: MangqiPiece.ColorSide, all_caps: Array
) -> Array:
	var out: Array = []
	for m in all_caps:
		if m == null or m.is_flip:
			continue
		var t: MangqiPiece = board.get_piece(m.to_x, m.to_y)
		if t == null or not t.is_on_board or not t.is_revealed:
			continue
		if t.color == side:
			continue
		out.append(m)
	return out

## 兼容 EAT_CHARIOT_BEFORE_CHASE／舊煙測：敵明車子集（由 any_revealed 過濾）
func _diff5_aggro_v2_enemy_chariot_caps(
	board: MangqiBoard, side: MangqiPiece.ColorSide, all_caps: Array
) -> Array:
	var out: Array = []
	for m in _diff5_aggro_v2_any_revealed_caps(board, side, all_caps):
		var t: MangqiPiece = board.get_piece(m.to_x, m.to_y)
		if t != null and t.type == MangqiPiece.Type.CHARIOT:
			out.append(m)
	return out

## 壓力閑步：落點可威脅敵明將／車（逼殺／縮空間）
func _diff5_aggro_v2_kill_pressure_moves(
	board: MangqiBoard, side: MangqiPiece.ColorSide, opp: MangqiPiece.ColorSide, pressure_quiet: Array
) -> Array:
	var out: Array = []
	for m in pressure_quiet:
		if m == null or m.is_flip or m.is_capture:
			continue
		if MangqiAiEval.gives_free_capture(board, m, side):
			continue
		# NO_UNPIN_MAJOR_GUARD：雙保險（建池時已濾）
		if _quiet_unpins_own_major(board, m, side):
			continue
		var sim: MangqiBoard = MangqiAiEval.simulate_move(board, m, side)
		var landed: MangqiPiece = sim.get_piece(m.to_x, m.to_y)
		if landed == null or not landed.is_revealed or landed.color != side:
			continue
		var dx := [1, -1, 0, 0]
		var dy := [0, 0, 1, -1]
		for d in 4:
			var tx: int = m.to_x + dx[d]
			var ty: int = m.to_y + dy[d]
			if not sim.is_in_bounds(tx, ty):
				continue
			var t: MangqiPiece = sim.get_piece(tx, ty)
			if t == null or not t.is_on_board or not t.is_revealed or t.color != opp:
				continue
			if t.type != MangqiPiece.Type.GENERAL and t.type != MangqiPiece.Type.CHARIOT:
				continue
			if MangqiCaptureRules.can_capture(landed, t):
				out.append(m)
				break
	return out

## --- DIFF5_AGGRO_V1（agr≥5 only） ---

## 明棋子力合計（Scaled 分；暗子不算）。lead_half_cols 非空時只計半盤欄。
func _diff5_revealed_material(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var total: int = 0
	var half_filter: bool = not lead_half_cols.is_empty()
	for x in MangqiBoard.WIDTH:
		if half_filter and not _lead_half_has_col(x):
			continue
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed:
				continue
			if p.color != side:
				continue
			total += scaled_piece_value(board, side, p.type)
	return total

func _lead_half_has_col(x: int) -> bool:
	for c in lead_half_cols:
		if int(c) == x:
			return true
	return false

func _diff5_revealed_material_lead(board: MangqiBoard, side: MangqiPiece.ColorSide) -> bool:
	return _diff5_revealed_material(board, side) > _diff5_revealed_material(board, _opp(side))

## 該格己明子是否無安全逃離（含吃後仍被咬）→ 絕境
func _diff5_piece_is_doomed(board: MangqiBoard, side: MangqiPiece.ColorSide, x: int, y: int) -> bool:
	var p: MangqiPiece = board.get_piece(x, y)
	if p == null or not p.is_on_board or not p.is_revealed or p.color != side:
		return false
	if not MangqiAiEval.is_under_attack(board, x, y, side):
		return false
	var legal: Array = MangqiAiEval.legal_moves(board, side)
	for m in legal:
		if m == null or m.is_flip:
			continue
		if int(m.from_x) != x or int(m.from_y) != y:
			continue
		var sim: MangqiBoard = MangqiAiEval.simulate_move(board, m, side)
		var landed: MangqiPiece = sim.get_piece(m.to_x, m.to_y)
		if landed == null or not landed.is_on_board or landed.color != side:
			continue
		if not MangqiAiEval.is_under_attack(sim, m.to_x, m.to_y, side):
			return false
	return true

func _diff5_any_doomed(board: MangqiBoard, side: MangqiPiece.ColorSide) -> bool:
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			if _diff5_piece_is_doomed(board, side, x, y):
				return true
	return false

## 絕境：吃能吃到的敵方最大棋；必死子可吃時優先用該子
func _diff5_desperate_max_capture(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	if not _diff5_any_doomed(board, side):
		return null
	var best_gain: int = 0
	var doomed_pool: Array = []
	var other_pool: Array = []
	for m in legal:
		if m == null or m.is_flip:
			continue
		var gain: int = _capture_gain(board, m)
		if gain <= 0 and not m.is_capture:
			continue
		if gain <= 0:
			var t0: MangqiPiece = board.get_piece(m.to_x, m.to_y)
			if t0 != null and t0.is_revealed and t0.color != side:
				gain = scaled_piece_value(board, t0.color, t0.type)
			else:
				continue
		var from_doomed: bool = _diff5_piece_is_doomed(board, side, m.from_x, m.from_y)
		if gain > best_gain:
			best_gain = gain
			doomed_pool.clear()
			other_pool.clear()
			if from_doomed:
				doomed_pool.append(m)
			else:
				other_pool.append(m)
		elif gain == best_gain:
			if from_doomed:
				doomed_pool.append(m)
			else:
				other_pool.append(m)
	if best_gain <= 0:
		return null
	if doomed_pool.size() > 0:
		return _pick_best_net(board, side, doomed_pool)
	if other_pool.size() > 0:
		return _pick_best_net(board, side, other_pool)
	return null

func _diff5_min_enemy_dist(board: MangqiBoard, x: int, y: int, opp: MangqiPiece.ColorSide) -> int:
	var best: int = 999
	for ex in MangqiBoard.WIDTH:
		for ey in MangqiBoard.HEIGHT:
			var e: MangqiPiece = board.get_piece(ex, ey)
			if e == null or not e.is_on_board or not e.is_revealed:
				continue
			if e.color != opp:
				continue
			var d: int = absi(x - ex) + absi(y - ey)
			if d < best:
				best = d
	return best

## 車／將向前靠近敵明子（或壓力貼）
func _diff5_is_major_advance(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide, opp: MangqiPiece.ColorSide) -> bool:
	if move == null or move.is_flip or move.is_capture:
		return false
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover == null or not mover.is_revealed or mover.color != side:
		return false
	if mover.type != MangqiPiece.Type.CHARIOT and mover.type != MangqiPiece.Type.GENERAL:
		return false
	# 禁長捉已在建池時濾；此處只看推進
	var before: int = _diff5_min_enemy_dist(board, move.from_x, move.from_y, opp)
	var after: int = _diff5_min_enemy_dist(board, move.to_x, move.to_y, opp)
	if after < before:
		return true
	if _is_pressure_step(board, move, side, opp):
		return true
	return false

func _diff5_filter_major_movers(board: MangqiBoard, moves: Array) -> Array:
	var out: Array = []
	for m in moves:
		if m == null or m.is_flip:
			continue
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if mover == null or not mover.is_revealed:
			continue
		if mover.type == MangqiPiece.Type.CHARIOT or mover.type == MangqiPiece.Type.GENERAL:
			out.append(m)
	return out

func _diff5_major_advance_moves(
	board: MangqiBoard,
	side: MangqiPiece.ColorSide,
	opp: MangqiPiece.ColorSide,
	pressure_quiet: Array,
	safe_quiet: Array
) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for pool in [pressure_quiet, safe_quiet]:
		for m in pool:
			if m == null:
				continue
			var key: String = "%d,%d>%d,%d" % [m.from_x, m.from_y, m.to_x, m.to_y]
			if seen.has(key):
				continue
			if not _diff5_is_major_advance(board, m, side, opp):
				continue
			# 安全：落點不被咬
			if MangqiAiEval.gives_free_capture(board, m, side):
				continue
			# NO_UNPIN_MAJOR_GUARD：雙保險
			if _quiet_unpins_own_major(board, m, side):
				continue
			seen[key] = true
			out.append(m)
	return out

## 明車推進 ＞ 明將推進 ＞ 其餘
func _pick_diff5_major_advance(board: MangqiBoard, side: MangqiPiece.ColorSide, moves: Array) -> MangqiMove:
	var chariots: Array = []
	var gens: Array = []
	var other: Array = []
	for m in moves:
		if m == null:
			continue
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if mover == null:
			other.append(m)
			continue
		if mover.type == MangqiPiece.Type.CHARIOT:
			chariots.append(m)
		elif mover.type == MangqiPiece.Type.GENERAL:
			gens.append(m)
		else:
			other.append(m)
	var pool: Array = chariots if chariots.size() > 0 else (gens if gens.size() > 0 else other)
	if pool.is_empty():
		return _pick(moves)
	# 同池：靠近敵較多者優先
	var opp: MangqiPiece.ColorSide = _opp(side)
	var best: int = -2147483648
	var top: Array = []
	for m in pool:
		var before: int = _diff5_min_enemy_dist(board, m.from_x, m.from_y, opp)
		var after: int = _diff5_min_enemy_dist(board, m.to_x, m.to_y, opp)
		var sc: int = (before - after) * 100
		if m != null:
			var mv: MangqiPiece = board.get_piece(m.from_x, m.from_y)
			if mv != null and mv.type == MangqiPiece.Type.CHARIOT:
				sc += 20
			elif mv != null and mv.type == MangqiPiece.Type.GENERAL:
				sc += 10
		if sc > best:
			best = sc
			top.clear()
			top.append(m)
		elif sc == best:
			top.append(m)
	return _pick(top if top.size() > 0 else pool)
