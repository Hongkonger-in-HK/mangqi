## Stack AI: capture-value, post-move safety, flip timing, anti-cycle, height preference.
## HARD §7: 領先強制吃／垂吃、雙選預設吃、低2踏強敵硬禁、有吃強壓翻。
## Scope: 立體盲棋 only — no rule / UI / classic / four changes.
class_name MangqiStackAi
extends RefCounted

## 學校流程 高／中／低（雙人熱座不使用）。高＝現況＋禁送子；中＝稍保守；低＝較常翻子／較易犯錯。
enum Difficulty { HIGH, MID, LOW }
var difficulty: int = Difficulty.HIGH

const HASH_WINDOW: int = 24
const LONG_GAME_PLIES: int = 80
const VERY_LONG_PLIES: int = 160

## Material (將＞車／士／象＞馬／炮＞卒). 卒將例外只影響能否吃，不改將的高分值。
const VAL_GENERAL: int = 100
const VAL_ADVISOR: int = 50
const VAL_CHARIOT: int = 48
const VAL_ELEPHANT: int = 42
const VAL_CANNON: int = 35
const VAL_HORSE: int = 32
const VAL_SOLDIER: int = 15

var rng := RandomNumberGenerator.new()
## Recent position hashes (current board before each choose) for anti-cycle.
var _recent_hashes: Array = []
## Consecutive STEP/DESCEND without capture/flip — curb empty shuffling.
var _quiet_streak: int = 0

func _init() -> void:
	rng.randomize()

func reset_history() -> void:
	_recent_hashes.clear()
	_quiet_streak = 0

func choose_move(rules: MangqiStackRules) -> MangqiStackMove:
	if rules == null or rules.is_finished():
		return null
	var moves: Array = rules.get_legal_moves()
	if moves.is_empty():
		return null
	# 2026-11-22 禁送子：另有非送子著（翻／安全踏降／安全吃）則不可走立刻被吃且淨交換<=0 的著。
	moves = _filter_sacrifice_moves(rules, moves)
	if moves.is_empty():
		return null

	var cur_hash: int = _position_hash(rules)
	_recent_hashes.append(cur_hash)
	while _recent_hashes.size() > HASH_WINDOW:
		_recent_hashes.pop_front()

	var dark_tops: int = _count_dark_tops(rules)
	var plies: int = rules.plies_played
	var long_game: bool = plies >= LONG_GAME_PLIES
	var very_long: bool = plies >= VERY_LONG_PLIES

	# Dual targets: same from→to with both CAPTURE and STEP available.
	var dual_cap_keys: Dictionary = {}
	for m in moves:
		var mv0 := m as MangqiStackMove
		if mv0.kind != MangqiStackMove.Kind.CAPTURE and mv0.kind != MangqiStackMove.Kind.STEP:
			continue
		var key := "%d,%d->%d,%d" % [mv0.from_x, mv0.from_y, mv0.to_x, mv0.to_y]
		var info: Dictionary = dual_cap_keys.get(key, {"cap": false, "step": false})
		if mv0.kind == MangqiStackMove.Kind.CAPTURE:
			info["cap"] = true
		else:
			info["step"] = true
		dual_cap_keys[key] = info

	var scored: Array = []
	var best_cap_val: int = -1
	for m in moves:
		var mv1 := m as MangqiStackMove
		if mv1.kind == MangqiStackMove.Kind.CAPTURE or mv1.kind == MangqiStackMove.Kind.VCAPTURE:
			var cv0: int = _capture_victim_value(rules, mv1)
			if cv0 > best_cap_val:
				best_cap_val = cv0

	var mat_lead: int = _material_lead(rules)
	var step_vcapture_keys: Dictionary = _steps_enabling_vcapture(rules, moves)
	var has_safe_cap_preview: bool = false
	for m in moves:
		var mv := m as MangqiStackMove
		var s: int = _score_move(rules, mv, dark_tops, long_game, very_long, best_cap_val, mat_lead)
		# Dual-select §7：同格可移可吃預設吃（除非 STEP 垂吃淨值更高另加）
		var dkey := "%d,%d->%d,%d" % [mv.from_x, mv.from_y, mv.to_x, mv.to_y]
		if dual_cap_keys.has(dkey) and dual_cap_keys[dkey]["cap"] and dual_cap_keys[dkey]["step"]:
			if mv.kind == MangqiStackMove.Kind.CAPTURE:
				s += 420
			elif mv.kind == MangqiStackMove.Kind.STEP:
				# 僅當本 STEP 可立刻垂吃時保留；否則硬壓
				if step_vcapture_keys.has(dkey):
					s -= 40
				else:
					s -= 900
		# 垂吃組合：STEP 後可立刻 VCAPTURE
		if mv.kind == MangqiStackMove.Kind.STEP and step_vcapture_keys.has(dkey):
			s += 220
		scored.append({"mv": mv, "score": s})
		if (mv.kind == MangqiStackMove.Kind.CAPTURE or mv.kind == MangqiStackMove.Kind.VCAPTURE) \
				and s >= 500:
			has_safe_cap_preview = true

	# 有安全吃時強壓翻；領先再壓 STEP／DESCEND。中／低檔削弱此壓制以可分辨。
	if has_safe_cap_preview:
		for entry in scored:
			var mv2: MangqiStackMove = entry["mv"]
			if mv2.kind == MangqiStackMove.Kind.FLIP:
				var crush: int = 2200 if dark_tops < 22 else 1200
				if difficulty == Difficulty.MID:
					crush = 200
				elif difficulty == Difficulty.LOW:
					crush = 0
				entry["score"] = int(entry["score"]) - crush
			elif mat_lead > 20 and (mv2.kind == MangqiStackMove.Kind.STEP or mv2.kind == MangqiStackMove.Kind.DESCEND):
				if difficulty != Difficulty.LOW:
					entry["score"] = int(entry["score"]) - 400
	_apply_difficulty_score_bias(rules, scored, dark_tops)
	# Empty-shuffle curb.
	if _quiet_streak >= 6:
		var crush: int = mini(1000, (_quiet_streak - 5) * 140)
		for entry in scored:
			var mk: MangqiStackMove = entry["mv"]
			if mk.kind == MangqiStackMove.Kind.STEP or mk.kind == MangqiStackMove.Kind.DESCEND:
				entry["score"] = int(entry["score"]) - crush

	scored.sort_custom(func(a, b): return int(a["score"]) > int(b["score"]))

	# §7 雙選硬規則：同格可吃可踏 → 一律吃（不開放 STEP 例外，垂吃另著再取）
	var dual_force_keys: Dictionary = {}
	for dk in dual_cap_keys.keys():
		var info = dual_cap_keys[dk]
		if bool(info.get("cap", false)) and bool(info.get("step", false)):
			dual_force_keys[dk] = true

	var filtered: Array = []
	for entry in scored:
		var mv_e: MangqiStackMove = entry["mv"]
		var ke := "%d,%d->%d,%d" % [mv_e.from_x, mv_e.from_y, mv_e.to_x, mv_e.to_y]
		if mv_e.kind == MangqiStackMove.Kind.STEP and dual_force_keys.has(ke):
			continue  # drop STEP when CAPTURE twin exists
		# §7：低2踏強敵硬禁
		if mv_e.kind == MangqiStackMove.Kind.STEP and _is_low2_stronger_enemy(rules, mv_e):
			continue
		filtered.append(entry)
	if filtered.is_empty():
		# 回退：仍禁雙選 STEP 與低2踏強敵
		for entry_fb in scored:
			var mv_fb: MangqiStackMove = entry_fb["mv"]
			var kfb := "%d,%d->%d,%d" % [mv_fb.from_x, mv_fb.from_y, mv_fb.to_x, mv_fb.to_y]
			if mv_fb.kind == MangqiStackMove.Kind.STEP and dual_force_keys.has(kfb):
				continue
			if mv_fb.kind == MangqiStackMove.Kind.STEP and _is_low2_stronger_enemy(rules, mv_fb):
				continue
			filtered.append(entry_fb)
	if filtered.is_empty():
		filtered = scored

	var best_s: int = int(filtered[0]["score"])
	var band: int = 60
	if difficulty == Difficulty.LOW:
		band = 800  # 低檔較易從次佳著裡犯錯
	var pool: Array = []
	for entry in filtered:
		if int(entry["score"]) >= best_s - band:
			pool.append(entry["mv"])
		else:
			break
	if pool.is_empty():
		pool.append(filtered[0]["mv"])
	if difficulty == Difficulty.LOW and filtered.size() > 1 and rng.randf() < 0.40:
		# 四成機會在全部非送子著裡亂抽，讓低檔明顯較易犯錯。
		pool = []
		for entry_w in filtered:
			pool.append(entry_w["mv"])
	var chosen: MangqiStackMove = pool[rng.randi_range(0, pool.size() - 1)] as MangqiStackMove
	# 最終保險：若仍抽到低2踏強敵，改抽 pool／filtered 內非低2
	if chosen != null and chosen.kind == MangqiStackMove.Kind.STEP and _is_low2_stronger_enemy(rules, chosen):
		var safe_pool: Array = []
		for pm in pool:
			var pmx: MangqiStackMove = pm as MangqiStackMove
			if pmx.kind == MangqiStackMove.Kind.STEP and _is_low2_stronger_enemy(rules, pmx):
				continue
			safe_pool.append(pmx)
		if safe_pool.is_empty():
			for entry_s in filtered:
				var pmy: MangqiStackMove = entry_s["mv"]
				if pmy.kind == MangqiStackMove.Kind.STEP and _is_low2_stronger_enemy(rules, pmy):
					continue
				safe_pool.append(pmy)
		if not safe_pool.is_empty():
			chosen = safe_pool[rng.randi_range(0, safe_pool.size() - 1)] as MangqiStackMove
	if chosen.kind == MangqiStackMove.Kind.STEP or chosen.kind == MangqiStackMove.Kind.DESCEND:
		_quiet_streak += 1
	else:
		_quiet_streak = 0
	return _apply_sacrifice_gate(rules, moves, chosen)

func _score_move(rules: MangqiStackRules, mv: MangqiStackMove, dark_tops: int,
		long_game: bool, very_long: bool, best_cap_val: int, mat_lead: int = 0) -> int:
	var score: int = 0
	var side: MangqiPiece.ColorSide = rules.side_to_move
	var gain: int = 0
	var mover_val: int = 0
	var src_h: int = rules.board.height_at(mv.from_x, mv.from_y)
	var dest_h: int = rules.board.height_at(mv.to_x, mv.to_y)
	var mover: MangqiPiece = rules.board.top_at(mv.from_x, mv.from_y)

	if mover != null and mover.is_revealed:
		mover_val = piece_value(mover.type)

	match mv.kind:
		MangqiStackMove.Kind.CAPTURE, MangqiStackMove.Kind.VCAPTURE:
			gain = _capture_victim_value(rules, mv)
			score = 1200 + gain * 12
			if gain < best_cap_val:
				score -= (best_cap_val - gain) * 14
			if mv.kind == MangqiStackMove.Kind.VCAPTURE:
				score += 120
			if long_game:
				score += 200
			if very_long:
				score += 320
			# §7：領先強制吃／垂吃
			if mat_lead > 20:
				score += 500 + mini(mat_lead, 200)
			elif mat_lead > 0:
				score += 220
			if mat_lead > 40:
				score += 350

		MangqiStackMove.Kind.STEP:
			score = 120
			var dest_top: MangqiPiece = rules.board.top_at(mv.to_x, mv.to_y)
			var final_h: int = dest_h + 1
			# Height is a tie-breaker (avoid endless climb loops).
			if final_h >= 3:
				score += 28 + (final_h - 2) * 10
			elif final_h == 2:
				score += 8
			if dest_top != null:
				if not dest_top.is_revealed:
					score += 30
				elif dest_top.color == side:
					score += 35 + mini(final_h, 4) * 5
					if long_game:
						score -= 50
					if mat_lead > 20:
						score -= 100
				else:
					var enemy_ge: bool = false
					var enemy_stronger: bool = false
					if mover != null:
						var dr: int = MangqiCaptureRules.get_rank(dest_top.type)
						var mr: int = MangqiCaptureRules.get_rank(mover.type)
						enemy_ge = dr <= mr
						enemy_stronger = dr < mr
					# §7：低2踏強敵硬禁（分數地板）
					if dest_h <= src_h - 2:
						score -= 320
						if enemy_ge:
							score -= 800
						if enemy_stronger:
							score -= 5000  # 硬禁：低於幾乎所有合法著
					else:
						score += 40
						if enemy_ge:
							score -= 40
						if enemy_stronger:
							score -= 180
						if long_game:
							score += 80
			if very_long:
				score -= 80
			if mat_lead > 30:
				score -= 90

		MangqiStackMove.Kind.DESCEND:
			score = 50
			var final_d: int = dest_h + 1
			if src_h >= 3 and final_d < src_h:
				score -= 50 + (src_h - final_d) * 30
			if long_game:
				score -= 100
			if very_long:
				score -= 180
			if mat_lead > 20:
				score -= 120

		MangqiStackMove.Kind.FLIP:
			score = 150
			if dark_tops >= 24:
				score += 280
			elif dark_tops >= 16:
				score += 160
			elif dark_tops >= 10:
				score += 40
			else:
				score -= 80
			score += _flip_adjacency_bonus(rules, mv.from_x, mv.from_y, side) * 45
			if long_game and dark_tops > 0:
				score += 160
			if very_long and dark_tops > 0:
				score += 280
			# §7：領先禁止無威脅翻（高檔維持；中／低削弱，三檔可分辨）
			if difficulty == Difficulty.HIGH:
				if mat_lead > 0:
					score -= 350
				if mat_lead > 20:
					score -= 500
				if mat_lead > 40:
					score -= 700
			elif difficulty == Difficulty.MID:
				if mat_lead > 0:
					score -= 60
				if mat_lead > 20:
					score -= 40

		_:
			score = 0

	if mv.kind != MangqiStackMove.Kind.FLIP:
		var safety: Dictionary = _post_move_safety(rules, mv, side, gain, mover_val)
		if bool(safety.get("hung", false)):
			var net: int = int(safety.get("net", 0))
			if net <= 0:
				score -= 5000 + maxi(0, -net) * 8
			else:
				score -= 60
		if (mv.to_x != mv.from_x or mv.to_y != mv.from_y) \
				and _cell_under_capture_threat(rules, mv.from_x, mv.from_y, side):
			if mv.kind == MangqiStackMove.Kind.DESCEND or mv.kind == MangqiStackMove.Kind.STEP \
					or mv.kind == MangqiStackMove.Kind.CAPTURE:
				score += 180

		var after_hash: int = int(safety.get("hash", 0))
		if after_hash != 0 and _hash_seen_recently(after_hash):
			if mv.kind == MangqiStackMove.Kind.DESCEND:
				score -= 900
			elif mv.kind == MangqiStackMove.Kind.STEP:
				score -= 700

	return score

func _post_move_safety(rules: MangqiStackRules, mv: MangqiStackMove,
		side: MangqiPiece.ColorSide, gain: int, mover_val: int) -> Dictionary:
	var out := {"hung": false, "net": gain, "hash": 0}
	var fork: MangqiStackRules = _fork_rules(rules)
	var applied := MangqiStackMove.new(mv.kind, mv.from_x, mv.from_y, mv.to_x, mv.to_y)
	if not fork.try_apply(applied):
		return out
	out["hash"] = _position_hash(fork)
	var lx: int = mv.to_x
	var ly: int = mv.to_y
	if mv.kind == MangqiStackMove.Kind.VCAPTURE:
		lx = mv.from_x
		ly = mv.from_y
	var hung: bool = false
	for om in fork.get_legal_moves():
		var o := om as MangqiStackMove
		if o.kind != MangqiStackMove.Kind.CAPTURE and o.kind != MangqiStackMove.Kind.VCAPTURE:
			continue
		var tx: int = o.to_x
		var ty: int = o.to_y
		if o.kind == MangqiStackMove.Kind.VCAPTURE:
			tx = o.from_x
			ty = o.from_y
		if tx == lx and ty == ly:
			hung = true
			break
	out["hung"] = hung
	out["net"] = (gain - mover_val) if hung else gain
	return out

func _cell_under_capture_threat(rules: MangqiStackRules, x: int, y: int,
		side: MangqiPiece.ColorSide) -> bool:
	var top: MangqiPiece = rules.board.top_at(x, y)
	if top == null or not top.is_revealed or top.color != side:
		return false
	var fork: MangqiStackRules = _fork_rules(rules)
	fork.side_to_move = (
		MangqiPiece.ColorSide.BLACK if side == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)
	for om in fork.get_legal_moves():
		var o := om as MangqiStackMove
		if o.kind != MangqiStackMove.Kind.CAPTURE and o.kind != MangqiStackMove.Kind.VCAPTURE:
			continue
		var tx: int = o.to_x
		var ty: int = o.to_y
		if o.kind == MangqiStackMove.Kind.VCAPTURE:
			tx = o.from_x
			ty = o.from_y
		if tx == x and ty == y:
			return true
	return false

func _capture_victim_value(rules: MangqiStackRules, mv: MangqiStackMove) -> int:
	if mv.kind == MangqiStackMove.Kind.VCAPTURE:
		var below: MangqiPiece = rules.board.piece_below_top(mv.from_x, mv.from_y)
		if below != null:
			return piece_value(below.type)
		return 0
	var t: MangqiPiece = rules.board.top_at(mv.to_x, mv.to_y)
	if t != null:
		return piece_value(t.type)
	return 0

static func piece_value(t: int) -> int:
	match t:
		MangqiPiece.Type.GENERAL:
			return VAL_GENERAL
		MangqiPiece.Type.ADVISOR:
			return VAL_ADVISOR
		MangqiPiece.Type.CHARIOT:
			return VAL_CHARIOT
		MangqiPiece.Type.ELEPHANT:
			return VAL_ELEPHANT
		MangqiPiece.Type.CANNON:
			return VAL_CANNON
		MangqiPiece.Type.HORSE:
			return VAL_HORSE
		MangqiPiece.Type.SOLDIER:
			return VAL_SOLDIER
		_:
			return 10

func _flip_adjacency_bonus(rules: MangqiStackRules, x: int, y: int,
		side: MangqiPiece.ColorSide) -> int:
	var bonus: int = 0
	var dx := [1, -1, 0, 0]
	var dy := [0, 0, 1, -1]
	for d in 4:
		var nx: int = x + dx[d]
		var ny: int = y + dy[d]
		if not rules.board.is_in_bounds(nx, ny):
			continue
		var t: MangqiPiece = rules.board.top_at(nx, ny)
		if t != null and t.is_revealed and t.color == side:
			bonus += 1
	return bonus

func _count_dark_tops(rules: MangqiStackRules) -> int:
	var n: int = 0
	for x in MangqiStackBoard.WIDTH:
		for y in MangqiStackBoard.HEIGHT:
			var t: MangqiPiece = rules.board.top_at(x, y)
			if t != null and not t.is_revealed:
				n += 1
	return n

func _hash_seen_recently(h: int) -> bool:
	var lim: int = maxi(0, _recent_hashes.size() - 1)
	for i in lim:
		if int(_recent_hashes[i]) == h:
			return true
	return false

func _position_hash(rules: MangqiStackRules) -> int:
	var h: int = 1469598103
	const FNV: int = 16777619
	for x in MangqiStackBoard.WIDTH:
		for y in MangqiStackBoard.HEIGHT:
			var st: Array = rules.board.stack_at(x, y)
			h = (h ^ (st.size() + 1 + x * 17 + y * 41)) * FNV
			for p in st:
				var piece := p as MangqiPiece
				if piece == null:
					continue
				var code: int = int(piece.type) + 1
				code |= (1 if piece.is_revealed else 0) << 4
				code |= (1 if piece.color == MangqiPiece.ColorSide.RED else 2) << 5
				h = (h ^ code) * FNV
	h = (h ^ (int(rules.side_to_move) + 3)) * FNV
	return h


func _material_lead(rules: MangqiStackRules) -> int:
	var side: MangqiPiece.ColorSide = rules.side_to_move
	var opp: MangqiPiece.ColorSide = (
		MangqiPiece.ColorSide.BLACK if side == MangqiPiece.ColorSide.RED
		else MangqiPiece.ColorSide.RED
	)
	var me: int = 0
	var them: int = 0
	for x in MangqiStackBoard.WIDTH:
		for y in MangqiStackBoard.HEIGHT:
			for p in rules.board.stack_at(x, y):
				var piece := p as MangqiPiece
				if piece == null or not piece.is_revealed:
					continue
				var v: int = piece_value(piece.type)
				if piece.color == side:
					me += v
				elif piece.color == opp:
					them += v
	return me - them

## STEP keys that enable immediate VCAPTURE after apply.
func _steps_enabling_vcapture(rules: MangqiStackRules, moves: Array) -> Dictionary:
	var out: Dictionary = {}
	for m in moves:
		var mv := m as MangqiStackMove
		if mv.kind != MangqiStackMove.Kind.STEP:
			continue
		var fork: MangqiStackRules = _fork_rules(rules)
		var applied := MangqiStackMove.new(mv.kind, mv.from_x, mv.from_y, mv.to_x, mv.to_y)
		if not fork.try_apply(applied):
			continue
		fork.side_to_move = rules.side_to_move
		for om in fork.get_legal_moves():
			var o := om as MangqiStackMove
			if o.kind != MangqiStackMove.Kind.VCAPTURE:
				continue
			if o.from_x == mv.to_x and o.from_y == mv.to_y:
				var key := "%d,%d->%d,%d" % [mv.from_x, mv.from_y, mv.to_x, mv.to_y]
				out[key] = true
				break
	return out


func _is_low2_stronger_enemy(rules: MangqiStackRules, mv: MangqiStackMove) -> bool:
	if mv == null or mv.kind != MangqiStackMove.Kind.STEP:
		return false
	var src_h: int = rules.board.height_at(mv.from_x, mv.from_y)
	var dest_h: int = rules.board.height_at(mv.to_x, mv.to_y)
	var dest_top: MangqiPiece = rules.board.top_at(mv.to_x, mv.to_y)
	var mover: MangqiPiece = rules.board.top_at(mv.from_x, mv.from_y)
	if dest_top == null or mover == null:
		return false
	if not dest_top.is_revealed or not mover.is_revealed:
		return false
	if dest_top.color == mover.color:
		return false
	if dest_h > src_h - 2:
		return false
	# enemy stronger = lower rank number (same as sim_stack_ai_selfplay)
	return int(MangqiCaptureRules.get_rank(dest_top.type)) < int(MangqiCaptureRules.get_rank(mover.type))


func _apply_difficulty_score_bias(rules: MangqiStackRules, scored: Array, dark_tops: int) -> void:
	if difficulty == Difficulty.HIGH or scored.is_empty():
		return
	for entry in scored:
		var mv: MangqiStackMove = entry["mv"]
		var s: int = int(entry["score"])
		if difficulty == Difficulty.MID:
			if mv.kind == MangqiStackMove.Kind.FLIP:
				s += 1200
			elif mv.kind == MangqiStackMove.Kind.CAPTURE or mv.kind == MangqiStackMove.Kind.VCAPTURE:
				if _capture_victim_value(rules, mv) <= VAL_SOLDIER:
					s -= 2200  # 稍保守：有翻／其他著時不急吃小兵
			elif mv.kind == MangqiStackMove.Kind.STEP:
				s -= 80
		elif difficulty == Difficulty.LOW:
			if mv.kind == MangqiStackMove.Kind.FLIP:
				s += 2400
			elif mv.kind == MangqiStackMove.Kind.CAPTURE or mv.kind == MangqiStackMove.Kind.VCAPTURE:
				s -= 1600
			elif mv.kind == MangqiStackMove.Kind.DESCEND:
				s += 200
		entry["score"] = s

func _filter_sacrifice_moves(rules: MangqiStackRules, moves: Array) -> Array:
	if moves == null or moves.is_empty():
		return moves
	var kept: Array = []
	for m in moves:
		if not _is_sacrifice_move(rules, m as MangqiStackMove):
			kept.append(m)
	if kept.is_empty():
		return moves
	return kept

func _apply_sacrifice_gate(rules: MangqiStackRules, legal: Array, chosen: MangqiStackMove) -> MangqiStackMove:
	if chosen == null:
		return null
	var kept: Array = _filter_sacrifice_moves(rules, legal)
	if kept.is_empty():
		return chosen
	for m in kept:
		var o := m as MangqiStackMove
		if o.kind == chosen.kind and o.from_x == chosen.from_x and o.from_y == chosen.from_y \
				and o.to_x == chosen.to_x and o.to_y == chosen.to_y:
			return chosen
	return kept[0] as MangqiStackMove

func _is_sacrifice_move(rules: MangqiStackRules, mv: MangqiStackMove) -> bool:
	if rules == null or mv == null or mv.kind == MangqiStackMove.Kind.FLIP:
		return false
	var is_cap: bool = (
		mv.kind == MangqiStackMove.Kind.CAPTURE or mv.kind == MangqiStackMove.Kind.VCAPTURE
	)
	if is_cap:
		var victim: MangqiPiece = null
		if mv.kind == MangqiStackMove.Kind.VCAPTURE:
			victim = rules.board.piece_below_top(mv.from_x, mv.from_y)
		else:
			victim = rules.board.top_at(mv.to_x, mv.to_y)
		if victim != null and victim.type == MangqiPiece.Type.GENERAL:
			return false
	var gain: int = _capture_victim_value(rules, mv) if is_cap else 0
	var mover: MangqiPiece = rules.board.top_at(mv.from_x, mv.from_y)
	if mv.kind == MangqiStackMove.Kind.VCAPTURE:
		mover = rules.board.top_at(mv.from_x, mv.from_y)
	var mover_val: int = 0
	if mover != null and mover.is_revealed:
		mover_val = piece_value(mover.type)
	var safety: Dictionary = _post_move_safety(rules, mv, rules.side_to_move, gain, mover_val)
	var hung: bool = bool(safety.get("hung", false))
	var net: int = int(safety.get("net", 0))
	if is_cap:
		return net < 0
	return hung and net <= 0

func _fork_rules(src: MangqiStackRules) -> MangqiStackRules:
	## Deep-enough copy for one-ply safety checks. Does NOT reset global piece IDs.
	var r := MangqiStackRules.new()
	r.board.clear()
	for x in MangqiStackBoard.WIDTH:
		for y in MangqiStackBoard.HEIGHT:
			for p in src.board.stack_at(x, y):
				var op := p as MangqiPiece
				var np := MangqiPiece.new(op.type, op.color, op.is_revealed)
				np.is_on_board = op.is_on_board
				r.board.push_top(x, y, np)
	r.side_to_move = src.side_to_move
	r.plies_played = src.plies_played
	r.color_assigned = src.color_assigned
	r.outcome = src.outcome
	r.last_message = src.last_message
	return r
