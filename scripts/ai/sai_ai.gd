## sai — SAI_REWRITE_V2（Jacky 2026-11-04）
## 全知暗子。九條：(2)第1手翻己暗車 (3)將旁暗卒鏈 (4)敵明車旁己暗將鏈 (5)己明將旁敵暗車鏈
## (6)通用吃／翻 (7)1–20鄰接應變 (8)2–20兩步獵殺 (9)21+最少步必吃＋禁長捉。
## 優先：第1手 (2)>(7)>(6)；第2–20 (3)>(4)>(5)>(7)>(8)>(6)；第21+ (9)。鏈「下一手」承諾優先於同層。
## INTERRUPT_CHASE_INSTANT_CAP：鏈續／rule8 前，安全立刻吃敵明大子／正淨交換優先（不綁 lead；AI_PATCH_INTERRUPT_CHASE_INSTANT_CAP_20261105.md）。
## handoff：chao_sai／HANDOFF_MOVES=20→DIFF5 開關保留；選單 Sai＝handoff_enabled 預設 false。
## 舊 REWRITE_V1 七條／護角／第二車腳本已刪；下方 COMPAT 僅供 Grok／Scaled 靜態呼叫。
class_name MangqiSaiAi
extends RefCounted

const HANDOFF_MOVES: int = 20
const OUTRANK_FORCE_PLIES: int = 8
const OUTRANK_ESCAPE_ABORT: int = 3
const SAI_MUST_BREAK_CHASE_STREAK: int = 14
const HASH_WINDOW: int = 24

## 鏈承諾 kind
const CHAIN_NONE: String = ""
const CHAIN_R3_SOLDIER: String = "r3_soldier"  # 翻己暗卒後：翻／吃／追敵將
const CHAIN_R4_GEN_CHU: String = "r4_gen_chu"  # 翻己將後：吃／追敵明車
const CHAIN_R5_GEN_DARK_CHU: String = "r5_gen_dark_chu"  # 翻敵暗車後：吃／追

var _rng: RandomNumberGenerator
var moves_made: int = 0
var chase_ref: MangqiChaseDelay = null
var last_opp_move: MangqiMove = null
## 超Sai／RR 可開；選單 Sai 預設 false（REWRITE_V2）。
var handoff_target: String = "diff5"
var handoff_enabled: bool = false
var _scaled5: MangqiScaledAi = null
var _mid: MangqiMidAi = null
var _easy: MangqiEasyAi = null
var last_handoff_diff5: bool = false
var last_handoff_grok: bool = false
var last_handoff_gpt: bool = false
var force_full_sai: bool = false
var restrict_to_legal: Array = []
var _recent_hashes: Array = []

## 鏈承諾（對局內、該 Sai 實例）
var _chain_kind: String = CHAIN_NONE
var _chain_actor_id: int = -1
var _chain_target_id: int = -1
var _chain_ax: int = -1
var _chain_ay: int = -1
var _chain_tx: int = -1
var _chain_ty: int = -1

func _init(rng: RandomNumberGenerator = null) -> void:
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()

func reset_script() -> void:
	moves_made = 0
	_recent_hashes.clear()
	chase_ref = null
	last_opp_move = null
	last_handoff_diff5 = false
	last_handoff_grok = false
	last_handoff_gpt = false
	force_full_sai = false
	restrict_to_legal.clear()
	_scaled5 = null
	_mid = null
	_easy = null
	_clear_chain()

func _clear_chain() -> void:
	_chain_kind = CHAIN_NONE
	_chain_actor_id = -1
	_chain_target_id = -1
	_chain_ax = -1
	_chain_ay = -1
	_chain_tx = -1
	_chain_ty = -1

func _set_chain(kind: String, actor_id: int, target_id: int, ax: int, ay: int, tx: int, ty: int) -> void:
	_chain_kind = kind
	_chain_actor_id = actor_id
	_chain_target_id = target_id
	_chain_ax = ax
	_chain_ay = ay
	_chain_tx = tx
	_chain_ty = ty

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
	if chase != null:
		chase_ref = chase
	# 超Sai／舊 RR：handoff_enabled=true 且 target≠pure → ≥20 委託
	if moves_made >= HANDOFF_MOVES and handoff_enabled and not force_full_sai:
		var chase_pass: MangqiChaseDelay = chase if chase != null else chase_ref
		var tgt: String = handoff_target.strip_edges().to_lower()
		var pure_sai_target: bool = (
			tgt == "none" or tgt == "self" or tgt == "sai" or tgt == "off"
		)
		if not pure_sai_target:
			var out_move: MangqiMove = null
			if tgt == "mid" or tgt == "grok":
				if _mid == null:
					_mid = MangqiMidAi.new(_rng)
				last_handoff_diff5 = false
				last_handoff_grok = true
				last_handoff_gpt = false
				out_move = _mid.choose_move(board, side)
			elif tgt == "easy" or tgt == "gpt":
				if _easy == null:
					_easy = MangqiEasyAi.new(_rng)
				last_handoff_diff5 = false
				last_handoff_grok = false
				last_handoff_gpt = true
				out_move = _easy.choose_move(board, side)
			else:
				if _scaled5 == null:
					_scaled5 = MangqiScaledAi.new(_rng, 5)
					_scaled5.omniscient = true
					_scaled5.prefer_own_flip = true
					_scaled5.sai_v8_legacy = true
				_scaled5.chase_ref = chase_pass
				# DIFF5_AGGRO_V1：handoff 後段對齊 Sai ply（moves_made≥20 → 第21+ 優勢推進）
				_scaled5.moves_made = moves_made
				last_handoff_diff5 = true
				last_handoff_grok = false
				last_handoff_gpt = false
				out_move = _scaled5.choose_move(board, side, chase_pass)
			moves_made += 1
			last_opp_move = null
			var handoff_legal: Array = _clip_legal(MangqiAiEval.legal_moves(board, side))
			return MangqiAiEval.apply_sacrifice_gate(board, side, handoff_legal, out_move)
	last_handoff_diff5 = false
	last_handoff_grok = false
	last_handoff_gpt = false

	_remember_hash(board, side)
	var legal: Array = _clip_legal(MangqiAiEval.legal_moves(board, side))
	legal = filter_must_break_quiet_chase(board, side, legal)
	legal = MangqiAiEval.filter_sacrifice_moves(board, side, legal)

	var move: MangqiMove = null
	# INTERRUPT_CHASE_INSTANT_CAP：鏈續步前 — 安全立刻吃敵明大子／正淨交換（不綁 lead）
	if _chain_kind != CHAIN_NONE:
		move = _interrupt_chase_instant_cap(board, side, legal)
		if move == null:
			move = _try_chain_continue(board, side, legal)

	if move == null:
		if moves_made >= 20:
			move = rule9_min_steps_attack(board, side, legal)
		elif moves_made == 0:
			# 第1手：(2)>(7)>(6)
			move = rule2_first_flip_own_chariot(board, side, legal)
			if move == null:
				move = rule7_adjacent_response(board, side, legal)
			if move == null:
				move = rule6_general_eat_flip(board, side, legal)
		else:
			# 第2–20手：(3)>(4)>(5)>(7)>(INTERRUPT)>(8)>(6)
			move = rule3_soldier_beside_enemy_gen(board, side, legal)
			if move == null:
				move = rule4_own_dark_gen_beside_enemy_chu(board, side, legal)
			if move == null:
				move = rule5_enemy_dark_chu_beside_own_gen(board, side, legal)
			if move == null:
				move = rule7_adjacent_response(board, side, legal)
			# INTERRUPT_CHASE_INSTANT_CAP：rule8 獵殺續步前
			if move == null:
				move = _interrupt_chase_instant_cap(board, side, legal)
			if move == null:
				move = rule8_hunt_within_2(board, side, legal)
			if move == null:
				move = rule6_general_eat_flip(board, side, legal)

	if move == null:
		move = _fallback_any(board, side, legal)

	# 最終擋：安靜著會第3警判負 → 換非續追
	if move != null and _chase_would_lose(board, move, side) and not move.is_capture and not move.is_flip:
		var alt: MangqiMove = _fallback_break_chase(board, side, legal, move)
		if alt != null:
			move = alt

	move = MangqiAiEval.apply_sacrifice_gate(board, side, legal, move)
	_note_after_choose(board, side, move)
	moves_made += 1
	last_opp_move = null
	return move

func _note_after_choose(board: MangqiBoard, side: MangqiPiece.ColorSide, move: MangqiMove) -> void:
	# 鏈兌現後清；新鏈在各 rule 內設定
	if move == null:
		return
	# 若本手已完成吃目標，清鏈
	if _chain_kind != CHAIN_NONE and move.is_capture:
		if move.to_x == _chain_tx and move.to_y == _chain_ty:
			_clear_chain()
			return
		# 目標可能移動：吃到 target_id
		var t: MangqiPiece = board.get_piece(move.to_x, move.to_y)
		if t != null and t.id == _chain_target_id:
			_clear_chain()
			return
	# 更新 actor／target 座標（翻後仍保留鏈供下一手）
	if _chain_kind != CHAIN_NONE and move.is_flip:
		# 翻己 actor → 更新座標
		if move.from_x == _chain_ax and move.from_y == _chain_ay:
			pass
		# 翻敵將（r3）→ 目標仍在同格，保持
		pass

# ---------------------------------------------------------------------------
# (2) 僅第1手：優先翻己暗車
# ---------------------------------------------------------------------------
func rule2_first_flip_own_chariot(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	if moves_made != 0:
		return null
	return _flip_own_dark_of_type(board, side, legal, MangqiPiece.Type.CHARIOT, true)

# ---------------------------------------------------------------------------
# (3) 第2手起｜將旁暗卒鏈
# ---------------------------------------------------------------------------
func rule3_soldier_beside_enemy_gen(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var opp: MangqiPiece.ColorSide = _opp(side)
	var gens: Array = _find_all_generals(board, opp)  # 明或暗
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for g in gens:
		var gx: int = g.x
		var gy: int = g.y
		var gp: MangqiPiece = board.get_piece(gx, gy)
		if gp == null:
			continue
		for d in 4:
			var sx: int = gx + dx[d]
			var sy: int = gy + dy[d]
			if not board.is_in_bounds(sx, sy):
				continue
			var p: MangqiPiece = board.get_piece(sx, sy)
			if p == null or not p.is_on_board or p.color != side:
				continue
			if p.type != MangqiPiece.Type.SOLDIER:
				continue
			if p.is_revealed:
				continue  # 本條本手只翻暗兵；明兵追吃由鏈下一手
			# 安全情況下翻
			if forbids_flip_own_dark_if_immediately_eaten(board, sx, sy, side):
				continue
			var fl: MangqiMove = _find_flip(legal, sx, sy)
			if fl != null:
				_set_chain(CHAIN_R3_SOLDIER, p.id, gp.id, sx, sy, gx, gy)
				return fl
	return null

# ---------------------------------------------------------------------------
# (4) 敵明車旁己暗將鏈
# ---------------------------------------------------------------------------
func rule4_own_dark_gen_beside_enemy_chu(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var opp: MangqiPiece.ColorSide = _opp(side)
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var chu: MangqiPiece = board.get_piece(x, y)
			if chu == null or not chu.is_on_board or not chu.is_revealed:
				continue
			if chu.color != opp or chu.type != MangqiPiece.Type.CHARIOT:
				continue
			for d in 4:
				var gx: int = x + dx[d]
				var gy: int = y + dy[d]
				if not board.is_in_bounds(gx, gy):
					continue
				var g: MangqiPiece = board.get_piece(gx, gy)
				if g == null or not g.is_on_board or g.color != side:
					continue
				if g.type != MangqiPiece.Type.GENERAL or g.is_revealed:
					continue
				if forbids_flip_own_dark_if_immediately_eaten(board, gx, gy, side):
					continue
				var fl: MangqiMove = _find_flip(legal, gx, gy)
				if fl != null:
					_set_chain(CHAIN_R4_GEN_CHU, g.id, chu.id, gx, gy, x, y)
					return fl
	return null

# ---------------------------------------------------------------------------
# (5) 己明將旁敵暗車鏈
# ---------------------------------------------------------------------------
func rule5_enemy_dark_chu_beside_own_gen(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var opp: MangqiPiece.ColorSide = _opp(side)
	var gpos := _find_revealed_general(board, side)
	if gpos.x < 0:
		return null
	var gen: MangqiPiece = board.get_piece(gpos.x, gpos.y)
	if gen == null:
		return null
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for d in 4:
		var cx: int = gpos.x + dx[d]
		var cy: int = gpos.y + dy[d]
		if not board.is_in_bounds(cx, cy):
			continue
		var chu: MangqiPiece = board.get_piece(cx, cy)
		if chu == null or not chu.is_on_board or chu.is_revealed:
			continue
		if chu.color != opp or chu.type != MangqiPiece.Type.CHARIOT:
			continue
		# 安全情況下翻敵車（翻後己將不被立刻反吃？依字面：安全＝該步後該子…此處翻的是敵子，安全指翻後局面對己將安全）
		# 依字面：翻敵暗車；用「翻後己將不送死」啟發式
		var fl: MangqiMove = _find_flip(legal, cx, cy)
		if fl == null:
			continue
		# 不要求 forbids（敵子）；若翻後己將立刻被該車吃且無保護則仍翻（規格未禁）
		_set_chain(CHAIN_R5_GEN_DARK_CHU, gen.id, chu.id, gpos.x, gpos.y, cx, cy)
		return fl
	return null


# ---------------------------------------------------------------------------
# INTERRUPT_CHASE_INSTANT_CAP（不綁 lead）
# 安全、立刻可吃的敵明子：優先大子／net>0；可含吃將。打斷鏈續／獵殺黏住。
# ---------------------------------------------------------------------------
func _interrupt_chase_instant_cap(
	board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array
) -> MangqiMove:
	var best: MangqiMove = null
	var best_sc: int = -999999999
	for m in legal:
		if m == null or m.is_flip:
			continue
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		var tgt: MangqiPiece = board.get_piece(m.to_x, m.to_y)
		if mover == null or not mover.is_on_board or not mover.is_revealed or mover.color != side:
			continue
		if tgt == null or not tgt.is_on_board or not tgt.is_revealed or tgt.color == side:
			continue
		if not MangqiCaptureRules.can_capture(mover, tgt):
			continue
		var is_gen: bool = MangqiAiEval.is_general_capture(board, m)
		var is_major: bool = (
			tgt.type == MangqiPiece.Type.GENERAL or tgt.type == MangqiPiece.Type.CHARIOT
		)
		var net: int = MangqiAiEval.net_trade(board, m, side)
		# 優先大子／正淨交換；可含吃將
		if not (is_gen or net > 0 or (is_major and net >= 0)):
			continue
		# 安全：送吃且非吃將／非正淨則跳過
		if MangqiAiEval.gives_free_capture(board, m, side) and not is_gen and net <= 0:
			continue
		if _chase_would_lose(board, m, side) and not is_gen:
			continue
		var sc: int = net
		if is_gen:
			sc += 100000
		elif is_major:
			sc += 5000
		sc += MangqiAiEval.capture_gain(board, m)
		if sc > best_sc:
			best_sc = sc
			best = m
	return best

# ---------------------------------------------------------------------------
# 鏈下一手
# ---------------------------------------------------------------------------
func _try_chain_continue(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	if _chain_kind == CHAIN_NONE:
		return null
	# 刷新 actor／target 位置（可能因對方移動）
	var apos := _find_piece_pos(board, _chain_actor_id)
	var tpos := _find_piece_pos(board, _chain_target_id)
	if apos.x < 0 or tpos.x < 0:
		_clear_chain()
		return null
	_chain_ax = apos.x
	_chain_ay = apos.y
	_chain_tx = tpos.x
	_chain_ty = tpos.y
	var actor: MangqiPiece = board.get_piece(apos.x, apos.y)
	var target: MangqiPiece = board.get_piece(tpos.x, tpos.y)
	if actor == null or target == null or actor.color != side:
		_clear_chain()
		return null

	if _chain_kind == CHAIN_R3_SOLDIER:
		# 下一手：敵將仍暗 → 明兵安全時翻敵將；否則可吃則必須吃；否則安全追吃
		if not actor.is_revealed or actor.type != MangqiPiece.Type.SOLDIER:
			_clear_chain()
			return null
		if not target.is_revealed and target.type == MangqiPiece.Type.GENERAL:
			# 明兵安全？
			if not MangqiAiEval.is_under_attack(board, apos.x, apos.y, side):
				var flg: MangqiMove = _find_flip(legal, tpos.x, tpos.y)
				if flg != null:
					return flg
		# 可吃敵將 → 無論如何必須吃
		if target.is_revealed or true:
			# 全知：對暗將亦可經合法吃？暗棋通常不能被吃除非翻了。若仍暗且上面翻失敗，嘗試吃（多半無合法）
			var cap: MangqiMove = _find_capture_move(legal, apos.x, apos.y, tpos.x, tpos.y)
			if cap != null:
				# 規格：可吃則無論如何必須吃
				return cap
		# 安全追吃
		var chase_m: MangqiMove = _safe_approach_target(board, side, legal, apos.x, apos.y, tpos.x, tpos.y)
		if chase_m != null:
			return chase_m
		return null

	if _chain_kind == CHAIN_R4_GEN_CHU or _chain_kind == CHAIN_R5_GEN_DARK_CHU:
		if not actor.is_revealed or actor.type != MangqiPiece.Type.GENERAL:
			_clear_chain()
			return null
		# 明將可吃敵車 → 安全情況下吃
		var cap2: MangqiMove = _find_capture_move(legal, apos.x, apos.y, tpos.x, tpos.y)
		if cap2 != null:
			if not MangqiAiEval.gives_free_capture(board, cap2, side):
				return cap2
			# 不安全則不吃，改追
		var chase2: MangqiMove = _safe_approach_target(board, side, legal, apos.x, apos.y, tpos.x, tpos.y)
		if chase2 != null:
			return chase2
		return null

	_clear_chain()
	return null

func _safe_approach_target(
	board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array, sx: int, sy: int, tx: int, ty: int
) -> MangqiMove:
	var cands: Array = []
	var before: int = absi(sx - tx) + absi(sy - ty)
	for m in legal:
		if m == null or m.is_flip:
			continue
		if m.from_x != sx or m.from_y != sy:
			continue
		var after: int = absi(m.to_x - tx) + absi(m.to_y - ty)
		if after >= before:
			continue
		if MangqiAiEval.gives_free_capture(board, m, side) and not m.is_capture:
			continue
		cands.append(m)
	if cands.is_empty():
		return null
	# 偏好吃目標
	for m2 in cands:
		if m2.is_capture and m2.to_x == tx and m2.to_y == ty:
			return m2
	return _pick(cands)

# ---------------------------------------------------------------------------
# (6) 通用吃／翻
# ---------------------------------------------------------------------------
func rule6_general_eat_flip(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	# 我方明棋旁可吃敵明 → 馬上吃
	# 依字面＋與(7)b一致：有保護（送子）則跳過，避免破壞(7)b
	var eat: MangqiMove = _immediate_adj_capture_unprotected(board, side, legal)
	if eat != null:
		return eat
	# 翻明車旁能吃的敵暗（馬以下），下一手能吃就吃
	var fchu: MangqiMove = _flip_opp_dark_beside_own_type(
		board, side, legal, MangqiPiece.Type.CHARIOT, MangqiPiece.Type.HORSE, true
	)
	if fchu != null:
		return fchu
	# 翻己方隨機安全暗棋
	return _flip_own_random_safe_dark(board, side, legal)

func _immediate_adj_capture_unprotected(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var best: MangqiMove = null
	var best_g: int = -1
	for m in legal:
		if m == null or m.is_flip or not m.is_capture:
			continue
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		var tgt: MangqiPiece = board.get_piece(m.to_x, m.to_y)
		if mover == null or not mover.is_revealed or mover.color != side:
			continue
		if tgt == null or not tgt.is_revealed or tgt.color == side:
			continue
		if not MangqiCaptureRules.can_capture(mover, tgt):
			continue
		if not MangqiBoard.are_adjacent(m.from_x, m.from_y, m.to_x, m.to_y):
			continue
		# 有保護不吃（與(7)b一致；Docs 註依字面衝突處理）
		if MangqiAiEval.gives_free_capture(board, m, side) and not MangqiAiEval.is_general_capture(board, m):
			continue
		var g: int = MangqiAiEval.capture_gain(board, m)
		if g > best_g:
			best_g = g
			best = m
	return best

# ---------------------------------------------------------------------------
# (7) 第1–20手｜鄰接應變
# ---------------------------------------------------------------------------
func rule7_adjacent_response(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var opp: MangqiPiece.ColorSide = _opp(side)
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var mine: MangqiPiece = board.get_piece(x, y)
			if mine == null or not mine.is_on_board or not mine.is_revealed or mine.color != side:
				continue
			for d in 4:
				var ex: int = x + dx[d]
				var ey: int = y + dy[d]
				if not board.is_in_bounds(ex, ey):
					continue
				var ene: MangqiPiece = board.get_piece(ex, ey)
				if ene == null or not ene.is_on_board or not ene.is_revealed or ene.color != opp:
					continue
				# a. 對方比自己小（兵＞將）且無保護 → 吃
				if MangqiCaptureRules.can_capture(mine, ene):
					var cap: MangqiMove = _find_capture_move(legal, x, y, ex, ey)
					if cap == null:
						continue
					if not MangqiAiEval.gives_free_capture(board, cap, side):
						return cap
					# b. 有保護 → 不動這步吃（改其他）
					continue
				# 否則逃
				var esc_rev: MangqiMove = _escape_toward_protector(board, side, legal, x, y, true)
				if esc_rev != null:
					return esc_rev
				var esc_dark: MangqiMove = _escape_toward_protector(board, side, legal, x, y, false)
				if esc_dark != null:
					# d：向暗護逃；再翻該暗護 → 本手先逃，翻留後手（依字面「逃走，再翻」拆兩手）
					return esc_dark
				var any_esc: MangqiMove = _any_safe_escape(board, side, legal, x, y)
				if any_esc != null:
					return any_esc
	return null

func _escape_toward_protector(
	board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array, sx: int, sy: int, revealed_only: bool
) -> MangqiMove:
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	var candidates: Array = []
	for d in 4:
		var px: int = sx + dx[d]
		var py: int = sy + dy[d]
		if not board.is_in_bounds(px, py):
			continue
		var prot: MangqiPiece = board.get_piece(px, py)
		if prot == null or not prot.is_on_board or prot.color != side:
			continue
		if revealed_only and not prot.is_revealed:
			continue
		if not revealed_only and prot.is_revealed:
			continue
		if not revealed_only:
			if forbids_flip_own_dark_if_immediately_eaten(board, px, py, side):
				continue
		for m in legal:
			if m == null or m.is_flip or m.from_x != sx or m.from_y != sy:
				continue
			var before: int = absi(sx - px) + absi(sy - py)
			var after: int = absi(m.to_x - px) + absi(m.to_y - py)
			if after >= before:
				continue
			if MangqiAiEval.gives_free_capture(board, m, side) and not m.is_capture:
				continue
			candidates.append(m)
	if candidates.is_empty():
		return null
	return _pick(candidates)

func _any_safe_escape(
	board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array, sx: int, sy: int
) -> MangqiMove:
	var cands: Array = []
	for m in legal:
		if m == null or m.is_flip or m.from_x != sx or m.from_y != sy:
			continue
		if MangqiAiEval.gives_free_capture(board, m, side) and not m.is_capture:
			continue
		cands.append(m)
	if cands.is_empty():
		for m2 in legal:
			if m2 != null and not m2.is_flip and m2.from_x == sx and m2.from_y == sy:
				cands.append(m2)
	if cands.is_empty():
		return null
	return _pick(cands)

# ---------------------------------------------------------------------------
# (8) 第2–20手｜兩步內獵殺
# ---------------------------------------------------------------------------
func rule8_hunt_within_2(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	# a. 兩步內安全吃且敵無逃
	var hunt: MangqiMove = _safe_capture_no_escape_within_2(board, side, legal)
	if hunt != null:
		return hunt
	# b. 明車旁敵暗馬以下
	var f2: MangqiMove = _flip_opp_dark_beside_own_type(
		board, side, legal, MangqiPiece.Type.CHARIOT, MangqiPiece.Type.HORSE, true
	)
	if f2 != null:
		return f2
	# c. 明馬旁敵暗炮以下
	var f3: MangqiMove = _flip_opp_dark_beside_own_type(
		board, side, legal, MangqiPiece.Type.HORSE, MangqiPiece.Type.CANNON, true
	)
	if f3 != null:
		return f3
	# d. 明將旁暗棋非敵將非敵兵
	var f4: MangqiMove = _flip_dark_beside_own_general_not_gen_soldier(board, side, legal)
	if f4 != null:
		return f4
	# e. 己方隨機安全暗
	return _flip_own_random_safe_dark(board, side, legal)

# ---------------------------------------------------------------------------
# (9) 第21手起・最少步必吃＋禁長捉
# ---------------------------------------------------------------------------
func rule9_min_steps_attack(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var instant: MangqiMove = _best_instant_capture(board, side, legal)
	if instant != null and not _chase_would_lose(board, instant, side):
		return instant
	var best_move: MangqiMove = null
	var best_steps: int = 999
	var opp: MangqiPiece.ColorSide = _opp(side)
	var targets: Array = []
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var t: MangqiPiece = board.get_piece(x, y)
			if t == null or not t.is_on_board or t.color != opp:
				continue
			targets.append(Vector2i(x, y))
	for tgt in targets:
		var tp: MangqiPiece = board.get_piece(tgt.x, tgt.y)
		if tp == null:
			continue
		var skip_quiet_same: bool = false
		if chase_ref != null and chase_ref.current_pursuit_side == int(side):
			if chase_ref.current_pursuit_target_id == tp.id:
				if chase_ref.pursuit_streak >= SAI_MUST_BREAK_CHASE_STREAK - 1 or _chase_is_critical(side):
					skip_quiet_same = true
		for m in legal:
			if m == null:
				continue
			if skip_quiet_same and not m.is_capture and not m.is_flip and _move_extends_chase(board, m, side):
				continue
			if _chase_would_lose(board, m, side) and not m.is_capture:
				continue
			var steps: int = _estimate_capture_steps(board, side, m, tgt.x, tgt.y, tp)
			if steps < 0:
				continue
			if steps < best_steps:
				best_steps = steps
				best_move = m
			elif steps == best_steps and best_move != null:
				if m.is_capture and not best_move.is_capture:
					best_move = m
	if best_move != null:
		return best_move
	return _fallback_any(board, side, legal)

func _estimate_capture_steps(
	board: MangqiBoard, side: MangqiPiece.ColorSide, move: MangqiMove, tx: int, ty: int, target: MangqiPiece
) -> int:
	if move == null or target == null:
		return -1
	if move.is_flip and move.from_x == tx and move.from_y == ty:
		return 1
	if move.is_capture and move.to_x == tx and move.to_y == ty:
		var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
		if mover != null and MangqiCaptureRules.can_capture(mover, target):
			return 0
		return -1
	if move.is_flip:
		var fp: MangqiPiece = board.get_piece(move.from_x, move.from_y)
		if fp == null or fp.color != side:
			return -1
		if MangqiBoard.are_adjacent(move.from_x, move.from_y, tx, ty):
			var fake := MangqiPiece.new(fp.type, side, true)
			if MangqiCaptureRules.can_capture(fake, target):
				return 1
		return -1
	var mover2: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover2 == null or not mover2.is_revealed or mover2.color != side:
		return -1
	if target.is_revealed and not MangqiCaptureRules.can_capture(mover2, target):
		return -1
	var before: int = absi(move.from_x - tx) + absi(move.from_y - ty)
	var after: int = absi(move.to_x - tx) + absi(move.to_y - ty)
	if after >= before:
		return -1
	if after == 0:
		return 0
	return after

# ---------------------------------------------------------------------------
# 共用小工具
# ---------------------------------------------------------------------------
func _find_all_generals(board: MangqiBoard, side: MangqiPiece.ColorSide) -> Array:
	var out: Array = []
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and p.is_on_board and p.color == side and p.type == MangqiPiece.Type.GENERAL:
				out.append(Vector2i(x, y))
	return out

func _best_instant_capture(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var best: MangqiMove = null
	var best_g: int = -1
	for m in legal:
		if m == null or m.is_flip:
			continue
		var g: int = MangqiAiEval.capture_gain(board, m)
		if g <= 0 and not m.is_capture:
			continue
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		var tgt: MangqiPiece = board.get_piece(m.to_x, m.to_y)
		if mover == null or tgt == null or not tgt.is_revealed:
			continue
		if not MangqiCaptureRules.can_capture(mover, tgt):
			continue
		if MangqiAiEval.gives_free_capture(board, m, side) and not MangqiAiEval.is_general_capture(board, m):
			var net: int = MangqiAiEval.net_trade(board, m, side)
			if net < 0:
				continue
		if g > best_g:
			best_g = g
			best = m
	return best

func _safe_capture_no_escape_within_2(
	board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array
) -> MangqiMove:
	var opp: MangqiPiece.ColorSide = _opp(side)
	var best: MangqiMove = null
	var best_g: int = -1
	for m in legal:
		if m == null or m.is_flip:
			continue
		var mover: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if mover == null or not mover.is_revealed or mover.color != side:
			continue
		if m.is_capture:
			var t0: MangqiPiece = board.get_piece(m.to_x, m.to_y)
			if t0 == null or not t0.is_revealed:
				continue
			if not MangqiCaptureRules.can_capture(mover, t0):
				continue
			if escape_freedom(board, m.to_x, m.to_y) != 0:
				continue
			if MangqiAiEval.gives_free_capture(board, m, side):
				continue
			var g0: int = MangqiAiEval.capture_gain(board, m)
			if g0 > best_g:
				best_g = g0
				best = m
			continue
		for x in MangqiBoard.WIDTH:
			for y in MangqiBoard.HEIGHT:
				var ene: MangqiPiece = board.get_piece(x, y)
				if ene == null or not ene.is_on_board or not ene.is_revealed or ene.color != opp:
					continue
				if not MangqiCaptureRules.can_capture(mover, ene):
					continue
				if escape_freedom(board, x, y) != 0:
					continue
				var manh: int = absi(m.from_x - x) + absi(m.from_y - y)
				if manh > 2 or manh <= 0:
					continue
				var after: int = absi(m.to_x - x) + absi(m.to_y - y)
				if after >= manh:
					continue
				if MangqiAiEval.gives_free_capture(board, m, side):
					continue
				var g1: int = MangqiAiEval.material_value(ene.type)
				if g1 > best_g:
					best_g = g1
					best = m
	return best

func _flip_own_dark_of_type(
	board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array, t: MangqiPiece.Type, require_safe: bool
) -> MangqiMove:
	var cands: Array = []
	for m in legal:
		if m == null or not m.is_flip:
			continue
		var p: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if p == null or p.is_revealed or p.color != side or p.type != t:
			continue
		if require_safe and forbids_flip_own_dark_if_immediately_eaten(board, m.from_x, m.from_y, side):
			continue
		cands.append(m)
	if cands.is_empty():
		return null
	cands.sort_custom(func(a, b) -> bool:
		if a.from_y != b.from_y:
			return a.from_y < b.from_y
		return a.from_x < b.from_x
	)
	return cands[0]

func _flip_own_random_safe_dark(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	var cands: Array = []
	for m in legal:
		if m == null or not m.is_flip:
			continue
		var p: MangqiPiece = board.get_piece(m.from_x, m.from_y)
		if p == null or p.is_revealed or p.color != side:
			continue
		if forbids_flip_own_dark_if_immediately_eaten(board, m.from_x, m.from_y, side):
			continue
		cands.append(m)
	if cands.is_empty():
		return null
	return _pick(cands)

func _flip_opp_dark_beside_own_type(
	board: MangqiBoard,
	side: MangqiPiece.ColorSide,
	legal: Array,
	own_type: MangqiPiece.Type,
	max_opp_type: MangqiPiece.Type,
	_require_next_eat: bool
) -> MangqiMove:
	var opp: MangqiPiece.ColorSide = _opp(side)
	var max_rank: int = MangqiCaptureRules.get_rank(max_opp_type)
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	var cands: Array = []
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var mine: MangqiPiece = board.get_piece(x, y)
			if mine == null or not mine.is_on_board or not mine.is_revealed or mine.color != side:
				continue
			if mine.type != own_type:
				continue
			for d in 4:
				var ox: int = x + dx[d]
				var oy: int = y + dy[d]
				if not board.is_in_bounds(ox, oy):
					continue
				var ene: MangqiPiece = board.get_piece(ox, oy)
				if ene == null or not ene.is_on_board or ene.is_revealed or ene.color != opp:
					continue
				if MangqiCaptureRules.get_rank(ene.type) < max_rank:
					continue
				if not MangqiCaptureRules.can_capture(mine, ene):
					continue
				var fl: MangqiMove = _find_flip(legal, ox, oy)
				if fl != null:
					cands.append(fl)
	if cands.is_empty():
		return null
	return _pick(cands)

func _flip_dark_beside_own_general_not_gen_soldier(
	board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array
) -> MangqiMove:
	var gpos := _find_revealed_general(board, side)
	if gpos.x < 0:
		return null
	var opp: MangqiPiece.ColorSide = _opp(side)
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	var cands: Array = []
	var gen: MangqiPiece = board.get_piece(gpos.x, gpos.y)
	for d in 4:
		var ox: int = gpos.x + dx[d]
		var oy: int = gpos.y + dy[d]
		if not board.is_in_bounds(ox, oy):
			continue
		var p: MangqiPiece = board.get_piece(ox, oy)
		if p == null or not p.is_on_board or p.is_revealed:
			continue
		if p.color == opp and (p.type == MangqiPiece.Type.GENERAL or p.type == MangqiPiece.Type.SOLDIER):
			continue
		if p.color == opp and gen != null and not MangqiCaptureRules.can_capture(gen, p):
			continue
		var fl: MangqiMove = _find_flip(legal, ox, oy)
		if fl != null:
			cands.append(fl)
	if cands.is_empty():
		return null
	return _pick(cands)

func _fallback_any(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> MangqiMove:
	if legal.is_empty():
		legal = _clip_legal(MangqiAiEval.legal_moves(board, side))
	var cap: MangqiMove = _best_instant_capture(board, side, legal)
	if cap != null:
		return cap
	var quiet: Array = []
	for m in legal:
		if m == null or m.is_flip:
			continue
		if _chase_would_lose(board, m, side):
			continue
		if MangqiAiEval.gives_free_capture(board, m, side):
			continue
		quiet.append(m)
	if not quiet.is_empty():
		return _pick(quiet)
	var fl: MangqiMove = _flip_own_random_safe_dark(board, side, legal)
	if fl != null:
		return fl
	if not legal.is_empty():
		return _pick(legal)
	return null

func _fallback_break_chase(
	board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array, banned: MangqiMove
) -> MangqiMove:
	for m in legal:
		if m == null or m == banned:
			continue
		if _chase_would_lose(board, m, side) and not m.is_capture:
			continue
		if m.is_capture or m.is_flip:
			return m
		if not _move_extends_chase(board, m, side):
			return m
	return _fallback_any(board, side, legal)

func _find_capture_move(legal: Array, fx: int, fy: int, tx: int, ty: int) -> MangqiMove:
	for m in legal:
		if m == null or m.is_flip:
			continue
		if m.from_x == fx and m.from_y == fy and m.to_x == tx and m.to_y == ty:
			return m
	return null

func _find_flip(legal: Array, x: int, y: int) -> MangqiMove:
	for m in legal:
		if m != null and m.is_flip and m.from_x == x and m.from_y == y:
			return m
	return null

func _find_revealed_general(board: MangqiBoard, side: MangqiPiece.ColorSide) -> Vector2i:
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and p.is_on_board and p.is_revealed and p.color == side and p.type == MangqiPiece.Type.GENERAL:
				return Vector2i(x, y)
	return Vector2i(-1, -1)

func _pick(list: Array) -> MangqiMove:
	if list.is_empty():
		return null
	return list[_rng.randi_range(0, list.size() - 1)]

# --- 長捉輔助 -------------------------------------------------
func is_must_break_quiet_chase(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if chase_ref == null or board == null or move == null:
		return false
	if move.is_flip or move.is_capture:
		return false
	if MangqiAiEval.capture_gain(board, move) > 0:
		return false
	if chase_ref.current_pursuit_side != int(side):
		return false
	if chase_ref.pursuit_streak < SAI_MUST_BREAK_CHASE_STREAK:
		return false
	return _move_extends_chase(board, move, side)

func filter_must_break_quiet_chase(board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array) -> Array:
	if chase_ref == null:
		return legal
	if chase_ref.current_pursuit_side != int(side):
		return legal
	if chase_ref.pursuit_streak < SAI_MUST_BREAK_CHASE_STREAK:
		return legal
	var out: Array = []
	for m in legal:
		if m == null:
			continue
		if is_must_break_quiet_chase(board, m, side):
			continue
		out.append(m)
	if out.is_empty():
		return legal
	return out

func _chase_is_hot(side: MangqiPiece.ColorSide) -> bool:
	if chase_ref == null:
		return false
	if chase_ref.warning_count >= 1 and chase_ref.current_pursuit_side == int(side):
		return true
	var hot_streak: int = MangqiChaseDelay.PURSUIT_STEPS_BEFORE_WARNING - 2
	if chase_ref.pursuit_streak >= hot_streak and chase_ref.current_pursuit_side == int(side):
		return true
	return false

func _chase_is_critical(side: MangqiPiece.ColorSide) -> bool:
	if chase_ref == null:
		return false
	return chase_ref.warning_count >= 2 and chase_ref.current_pursuit_side == int(side)

func _chase_would_warn(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if chase_ref == null or move == null:
		return false
	var p: Dictionary = chase_ref.preview_observe(board, move, int(side))
	return bool(p.get("warned", false))

func _chase_would_lose(board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide) -> bool:
	if chase_ref == null or move == null:
		return false
	var p: Dictionary = chase_ref.preview_observe(board, move, int(side))
	return bool(p.get("would_lose", false))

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

func _remember_hash(board: MangqiBoard, side: MangqiPiece.ColorSide) -> void:
	var h: int = _board_hash(board, side)
	_recent_hashes.append(h)
	while _recent_hashes.size() > HASH_WINDOW:
		_recent_hashes.pop_front()

func _board_hash(board: MangqiBoard, side: MangqiPiece.ColorSide) -> int:
	var h: int = 1469598103
	const FNV: int = 16777619
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board:
				h = (h ^ (x * 17 + y * 41 + 3)) * FNV
				continue
			var code: int = int(p.type) + 1
			code |= (1 if p.is_revealed else 0) << 4
			code |= (1 if p.color == MangqiPiece.ColorSide.RED else 2) << 5
			h = (h ^ code ^ (x + y * 8)) * FNV
	h = (h ^ (int(side) + 7)) * FNV
	return h


# ---------------------------------------------------------------------------
# COMPAT — Grok／Scaled 仍呼叫的靜態 API（舊硬禁步數表不接入新 choose_move）
# ---------------------------------------------------------------------------

## Scaled omniscient：僅禁「翻己後立刻被吃」；舊步數翻對方硬禁已廢。
static func is_hard_banned_flip(
	board: MangqiBoard,
	move: MangqiMove,
	side: MangqiPiece.ColorSide,
	_moves_made: int = -1,
	_opp_flips_total: int = 0,
	_opp_flips_6_10: int = 0
) -> bool:
	if move == null or not move.is_flip:
		return false
	var x: int = move.from_x
	var y: int = move.from_y
	var p: MangqiPiece = board.get_piece(x, y)
	if p == null or not p.is_on_board or p.is_revealed:
		return false
	if p.color == side and forbids_flip_own_dark_if_immediately_eaten(board, x, y, side):
		return true
	return false

static func filter_hard_banned(
	board: MangqiBoard,
	side: MangqiPiece.ColorSide,
	legal: Array,
	moves_made: int = -1,
	opp_flips_total: int = 0,
	opp_flips_6_10: int = 0
) -> Array:
	var out: Array = []
	for m in legal:
		if m == null:
			continue
		if is_hard_banned_flip(board, m, side, moves_made, opp_flips_total, opp_flips_6_10):
			continue
		out.append(m)
	return out


# === COMPAT EXTRACTS ===
static func _threatened_gen_or_chariot_cells(board: MangqiBoard, side: MangqiPiece.ColorSide) -> Array:
	var out: Array = []
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or not p.is_revealed or p.color != side:
				continue
			if p.type != MangqiPiece.Type.GENERAL and p.type != MangqiPiece.Type.CHARIOT:
				continue
			if MangqiAiEval.is_under_attack(board, x, y, side):
				out.append(Vector2i(x, y))
	# GENERAL first
	out.sort_custom(func(a, b) -> bool:
		var pa: MangqiPiece = board.get_piece(a.x, a.y)
		var pb: MangqiPiece = board.get_piece(b.x, b.y)
		var va: int = 0 if pa != null and pa.type == MangqiPiece.Type.GENERAL else 1
		var vb: int = 0 if pb != null and pb.type == MangqiPiece.Type.GENERAL else 1
		return va < vb
	)
	return out

static func _attackers_of_cell(
	board: MangqiBoard, defender_side: MangqiPiece.ColorSide, x: int, y: int
) -> Array:
	var out: Array = []
	var target: MangqiPiece = board.get_piece(x, y)
	if target == null or not target.is_revealed:
		return out
	var opp: MangqiPiece.ColorSide = _opp(defender_side)
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for d in 4:
		var ax: int = x + dx[d]
		var ay: int = y + dy[d]
		var atk: MangqiPiece = board.get_piece(ax, ay)
		if atk == null or not atk.is_on_board or not atk.is_revealed or atk.color != opp:
			continue
		if MangqiCaptureRules.can_capture(atk, target):
			out.append(Vector2i(ax, ay))
	return out

# ---------------------------------------------------------------------------
# 硬禁
# ---------------------------------------------------------------------------

static func _opp(side: MangqiPiece.ColorSide) -> MangqiPiece.ColorSide:
	return (
		MangqiPiece.ColorSide.BLACK
		if side == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)
static func forbids_flip_own_dark_if_immediately_eaten(
	board: MangqiBoard, x: int, y: int, side: MangqiPiece.ColorSide
) -> bool:
	var p: MangqiPiece = board.get_piece(x, y)
	if p == null or not p.is_on_board or p.is_revealed:
		return false
	if p.color != side:
		return false
	var flip := MangqiMove.new(x, y, x, y, true, false)
	var sim: MangqiBoard = MangqiAiEval.simulate_move(board, flip, side)
	return MangqiAiEval.is_under_attack(sim, x, y, side)

static func escape_freedom(board: MangqiBoard, x: int, y: int) -> int:
	if board == null:
		return 0
	var p: MangqiPiece = board.get_piece(x, y)
	if p == null or not p.is_on_board or not p.is_revealed:
		return 0
	var n: int = 0
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for d in 4:
		var nx: int = x + dx[d]
		var ny: int = y + dy[d]
		if not board.is_in_bounds(nx, ny):
			continue
		var cell: MangqiPiece = board.get_piece(nx, ny)
		if cell == null:
			n += 1
			continue
		if not cell.is_on_board or not cell.is_revealed:
			continue
		if cell.color == p.color:
			continue
		if MangqiCaptureRules.can_capture(p, cell):
			n += 1
	return n


static func _count_adj_attackers(
	board: MangqiBoard, tx: int, ty: int, side: MangqiPiece.ColorSide, target: MangqiPiece
) -> int:
	var n: int = 0
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for d in 4:
		var ax: int = tx + dx[d]
		var ay: int = ty + dy[d]
		if not board.is_in_bounds(ax, ay):
			continue
		var a: MangqiPiece = board.get_piece(ax, ay)
		if a == null or not a.is_on_board or not a.is_revealed or a.color != side:
			continue
		if MangqiCaptureRules.can_capture(a, target):
			n += 1
	return n


static func _find_piece_pos(board: MangqiBoard, pid: int) -> Vector2i:
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and p.is_on_board and p.id == pid:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## 啟發式：≤ max_plies 己半手內，單路大子能否必吃小子。逃格充足且無夾擊 → false。
static func can_force_outrank_capture_within(
	board: MangqiBoard,
	cx: int,
	cy: int,
	tx: int,
	ty: int,
	side: MangqiPiece.ColorSide,
	max_plies: int = OUTRANK_FORCE_PLIES
) -> bool:
	if board == null:
		return false
	var chaser: MangqiPiece = board.get_piece(cx, cy)
	var target: MangqiPiece = board.get_piece(tx, ty)
	if chaser == null or target == null:
		return false
	if not chaser.is_on_board or not chaser.is_revealed or chaser.color != side:
		return false
	if not target.is_on_board or not target.is_revealed or target.color == side:
		return false
	if not MangqiCaptureRules.outranks_strictly(chaser, target):
		return false
	if not MangqiCaptureRules.can_capture(chaser, target):
		return false
	var adj_attackers: int = _count_adj_attackers(board, tx, ty, side, target)
	var freedom: int = escape_freedom(board, tx, ty)
	# 逃格夠＋無夾擊 → 單子難必吃（先於「已貼身」；吃子本身不經此閘）
	if freedom >= OUTRANK_ESCAPE_ABORT and adj_attackers < 2:
		return false
	if MangqiBoard.are_adjacent(cx, cy, tx, ty) and MangqiCaptureRules.can_capture(chaser, target):
		return true
	var manh0: int = absi(cx - tx) + absi(cy - ty)
	if freedom >= 2 and adj_attackers == 0 and manh0 > max_plies:
		return false

	var sim: MangqiBoard = board.clone()
	var cid: int = chaser.id
	var tid: int = target.id
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for _ply in max_plies:
		var cpos := _find_piece_pos(sim, cid)
		var tpos := _find_piece_pos(sim, tid)
		if cpos.x < 0 or tpos.x < 0:
			return false
		var cp: MangqiPiece = sim.get_piece(cpos.x, cpos.y)
		var tp: MangqiPiece = sim.get_piece(tpos.x, tpos.y)
		if cp == null or tp == null:
			return false
		if MangqiBoard.are_adjacent(cpos.x, cpos.y, tpos.x, tpos.y) and MangqiCaptureRules.can_capture(cp, tp):
			return true
		var best_nx: int = -1
		var best_ny: int = -1
		var best_key: int = 999999
		var cur_m: int = absi(cpos.x - tpos.x) + absi(cpos.y - tpos.y)
		for d in 4:
			var nx: int = cpos.x + dx[d]
			var ny: int = cpos.y + dy[d]
			if not sim.is_in_bounds(nx, ny):
				continue
			var cell: MangqiPiece = sim.get_piece(nx, ny)
			if cell != null:
				if cell.id == tid and MangqiCaptureRules.can_capture(cp, cell):
					return true
				continue
			var nm: int = absi(nx - tpos.x) + absi(ny - tpos.y)
			if nm >= cur_m:
				continue
			var key: int = nm * 10
			if nm != 1:
				key += 3
			if best_nx < 0 or key < best_key:
				best_key = key
				best_nx = nx
				best_ny = ny
		if best_nx < 0:
			return false
		sim.apply_move(MangqiMove.new(cpos.x, cpos.y, best_nx, best_ny))
		cpos = _find_piece_pos(sim, cid)
		tpos = _find_piece_pos(sim, tid)
		if cpos.x < 0 or tpos.x < 0:
			return false
		tp = sim.get_piece(tpos.x, tpos.y)
		cp = sim.get_piece(cpos.x, cpos.y)
		if tp == null or cp == null:
			return false
		var flee_nx: int = -1
		var flee_ny: int = -1
		var flee_key: int = -999999
		for d2 in 4:
			var fx: int = tpos.x + dx[d2]
			var fy: int = tpos.y + dy[d2]
			if not sim.is_in_bounds(fx, fy):
				continue
			var fcell: MangqiPiece = sim.get_piece(fx, fy)
			if fcell == null:
				var fm: int = absi(fx - cpos.x) + absi(fy - cpos.y)
				var ff: int = 0
				for d3 in 4:
					var qx: int = fx + dx[d3]
					var qy: int = fy + dy[d3]
					if sim.is_in_bounds(qx, qy) and sim.get_piece(qx, qy) == null:
						ff += 1
				var fk: int = fm * 10 + ff
				if fk > flee_key:
					flee_key = fk
					flee_nx = fx
					flee_ny = fy
			elif fcell.is_on_board and fcell.is_revealed and fcell.color == side:
				if MangqiCaptureRules.can_capture(tp, fcell):
					var fm2: int = absi(fx - cpos.x) + absi(fy - cpos.y)
					var fk2: int = fm2 * 10
					if fk2 > flee_key:
						flee_key = fk2
						flee_nx = fx
						flee_ny = fy
		if flee_nx >= 0:
			var fdest: MangqiPiece = sim.get_piece(flee_nx, flee_ny)
			var fmvd := MangqiMove.new(tpos.x, tpos.y, flee_nx, flee_ny, false, fdest != null)
			sim.apply_move(fmvd)
	var cpos_f := _find_piece_pos(sim, cid)
	var tpos_f := _find_piece_pos(sim, tid)
	if cpos_f.x < 0 or tpos_f.x < 0:
		return false
	var cpf: MangqiPiece = sim.get_piece(cpos_f.x, cpos_f.y)
	var tpf: MangqiPiece = sim.get_piece(tpos_f.x, tpos_f.y)
	if cpf == null or tpf == null:
		return false
	return MangqiBoard.are_adjacent(cpos_f.x, cpos_f.y, tpos_f.x, tpos_f.y) and MangqiCaptureRules.can_capture(cpf, tpf)


## 安靜落點貼住之對方明子（優先嚴格被壓級者）；無則 (-1,-1)。
static func _outrank_quiet_stick_target(
	board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide, mover: MangqiPiece
) -> Vector2i:
	var opp: MangqiPiece.ColorSide = _opp(side)
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	var prefer := Vector2i(-1, -1)
	for d in 4:
		var nx: int = move.to_x + dx[d]
		var ny: int = move.to_y + dy[d]
		if not board.is_in_bounds(nx, ny):
			continue
		var n: MangqiPiece = board.get_piece(nx, ny)
		if n == null or not n.is_on_board or not n.is_revealed or n.color != opp:
			continue
		if not MangqiCaptureRules.outranks_strictly(mover, n):
			continue
		if not MangqiCaptureRules.can_capture(mover, n):
			continue
		return Vector2i(nx, ny)
	return prefer


## 安靜縮距接近之對方明子（嚴格被壓級）；無則 (-1,-1)。
static func _outrank_quiet_approach_target(
	board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide, mover: MangqiPiece
) -> Vector2i:
	var opp: MangqiPiece.ColorSide = _opp(side)
	var best := Vector2i(-1, -1)
	var best_after: int = 999
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var n: MangqiPiece = board.get_piece(x, y)
			if n == null or not n.is_on_board or not n.is_revealed or n.color != opp:
				continue
			if not MangqiCaptureRules.outranks_strictly(mover, n):
				continue
			if not MangqiCaptureRules.can_capture(mover, n):
				continue
			var before: int = absi(move.from_x - x) + absi(move.from_y - y)
			var after: int = absi(move.to_x - x) + absi(move.to_y - y)
			if after >= before or after <= 0:
				continue
			if after < best_after:
				best_after = after
				best = Vector2i(x, y)
	return best


## 大子對小子、無法短步必吃的安靜貼身／縮距跟蹤。
static func is_outrank_futile_quiet_chase(
	board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide
) -> bool:
	if board == null or move == null or move.is_flip or move.is_capture:
		return false
	if board.get_piece(move.to_x, move.to_y) != null:
		return false
	# §8.10a／§8.8：受威脅將／車逃著（含將被卒追）勿當無謂大子追
	if is_sai88_mutual_or_escape_exempt(board, move, side):
		return false
	# §8.5 有效收網：允許幫手／殺手安靜推進
	if is_squeeze_2v1_outrank(board, side):
		return false
	var mover: MangqiPiece = board.get_piece(move.from_x, move.from_y)
	if mover == null or not mover.is_on_board or not mover.is_revealed or mover.color != side:
		return false
	var tgt: Vector2i = _outrank_quiet_stick_target(board, move, side, mover)
	if tgt.x < 0:
		tgt = _outrank_quiet_approach_target(board, move, side, mover)
	if tgt.x < 0:
		return false
	var prey: MangqiPiece = board.get_piece(tgt.x, tgt.y)
	if prey == null:
		return false
	if not MangqiCaptureRules.outranks_strictly(mover, prey):
		return false
	# 短步可必吃 → 非無謂
	if can_force_outrank_capture_within(
		board, move.from_x, move.from_y, tgt.x, tgt.y, side, OUTRANK_FORCE_PLIES
	):
		return false
	return true


static func filter_outrank_futile_quiet_chase(
	board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array
) -> Array:
	var out: Array = []
	for m in legal:
		if m == null:
			continue
		if is_outrank_futile_quiet_chase(board, m, side):
			continue
		out.append(m)
	if out.is_empty():
		return legal
	return out
static func is_immediate_hang_sacrifice(
	board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide
) -> bool:
	if move == null or move.is_flip:
		return false
	return MangqiAiEval.gives_free_capture(board, move, side)


## §8.8 豁免：優先6 同歸於盡／受威脅將車逃跑（即使落地仍可能被吃）。
static func is_sai88_mutual_or_escape_exempt(
	board: MangqiBoard, move: MangqiMove, side: MangqiPiece.ColorSide
) -> bool:
	if move == null or move.is_flip:
		return false
	var threatened: Array = _threatened_gen_or_chariot_cells(board, side)
	if threatened.is_empty():
		return false
	for tc in threatened:
		if move.from_x == tc.x and move.from_y == tc.y:
			return true  # 受威脅子移動／互吃
	var attackers: Array = []
	for tc2 in threatened:
		for a in _attackers_of_cell(board, side, tc2.x, tc2.y):
			var key := Vector2i(a.x, a.y)
			if not attackers.has(key):
				attackers.append(key)
	for ac in attackers:
		if move.to_x == ac.x and move.to_y == ac.y:
			return true  # 吃掉威脅者（同歸）
	return false


## §8.8 硬過濾：有非送子替代（含非翻）時去掉送子；過濾後空／只剩翻則放行送子（不得已）。
static func filter_immediate_hang_moves(
	board: MangqiBoard, side: MangqiPiece.ColorSide, legal: Array
) -> Array:
	if legal.is_empty():
		return legal
	var kept: Array = []
	for m in legal:
		if m == null:
			continue
		if m.is_flip:
			kept.append(m)
			continue
		if is_immediate_hang_sacrifice(board, m, side):
			if is_sai88_mutual_or_escape_exempt(board, m, side):
				kept.append(m)
			# else drop
			continue
		kept.append(m)
	var has_safe_non_flip := false
	for k in kept:
		if k != null and not k.is_flip:
			has_safe_non_flip = true
			break
	if not has_safe_non_flip:
		return legal  # 空集或只剩翻 → 允許送子
	return kept
static func is_squeeze_2v1_outrank(board: MangqiBoard, side: MangqiPiece.ColorSide) -> bool:
	if board == null:
		return false
	var opp: MangqiPiece.ColorSide = _opp(side)
	if board.count_pieces(side) < 2:
		return false
	if board.count_pieces(opp) != 1:
		return false
	var lone: MangqiPiece = null
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or p.color != opp:
				continue
			lone = p
			break
		if lone != null:
			break
	if lone == null or not lone.is_revealed:
		return false
	for x2 in MangqiBoard.WIDTH:
		for y2 in MangqiBoard.HEIGHT:
			var mine: MangqiPiece = board.get_piece(x2, y2)
			if mine == null or not mine.is_on_board or not mine.is_revealed or mine.color != side:
				continue
			if MangqiCaptureRules.can_capture(mine, lone):
				return true
	return false

