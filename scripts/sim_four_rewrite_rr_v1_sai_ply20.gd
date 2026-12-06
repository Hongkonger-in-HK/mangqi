## Headless: RR_FOUR_REWRITE_V1 補數 — 純新 Sai 六局於「Sai 下滿第20手」與終局盤面統計
## 不改 AI／不重掛 Web／不改選單。僅 sim dump。
## SMOKE：SMOKE_RR_FOUR_REWRITE_V1_SAI_PLY20_OK
extends SceneTree

const MAX_PLIES: int = 400
const OUT_JSON := "/workspace/mangqi-godot/Docs/sim_four_rewrite_rr_v1_sai_ply20.json"
const OUT_MD := "/workspace/mangqi-godot/Docs/sim_four_rewrite_rr_v1_sai_ply20.md"
const OUT_LOG := "/workspace/mangqi-godot/Docs/sim_four_rewrite_rr_v1_sai_ply20.log"

## 與 sim_four_rewrite_rr_v1.gd 六局 Sai 同 seed／顏色
const GAMES: Array = [
	# 對齊 sim_four_rewrite_rr_v1：ai_a=seed+11(a)、ai_b=seed+22(b)；紅黑依 a_is_red 對調
	{"n": 1, "a": "sai_pure", "b": "grok", "a_is_red": true, "seed": 20461104, "label": "sai_pure(R) vs grok"},
	{"n": 2, "a": "sai_pure", "b": "grok", "a_is_red": false, "seed": 20461201, "label": "grok(R) vs sai_pure"},
	{"n": 3, "a": "sai_pure", "b": "gpt", "a_is_red": true, "seed": 20461304, "label": "sai_pure(R) vs gpt"},
	{"n": 4, "a": "sai_pure", "b": "gpt", "a_is_red": false, "seed": 20461401, "label": "gpt(R) vs sai_pure"},
	{"n": 5, "a": "sai_pure", "b": "diff5", "a_is_red": true, "seed": 20461504, "label": "sai_pure(R) vs diff5"},
	{"n": 6, "a": "sai_pure", "b": "diff5", "a_is_red": false, "seed": 20461601, "label": "diff5(R) vs sai_pure"},
]

const TIERS: Dictionary = {
	"sai_pure": {"kind": "sai_pure", "label": "純新 Sai"},
	"grok": {"kind": "mid", "label": "純 Grok"},
	"gpt": {"kind": "easy", "label": "純 GPT"},
	"diff5": {"kind": "scaled", "agr": 5, "label": "難度5"},
}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SIM_FOUR_REWRITE_RR_V1_SAI_PLY20_BEGIN")
	var _chk := MangqiSaiAi.new(RandomNumberGenerator.new())
	if _chk.handoff_enabled:
		push_error("FAIL default handoff_enabled want false")
		quit(1)
		return
	print("SAI_PURE_HANDOFF_OFF_OK")

	var results: Array = []
	for gspec in GAMES:
		var a_id: String = str(gspec["a"])
		var b_id: String = str(gspec["b"])
		var a_is_red: bool = bool(gspec["a_is_red"])
		var red_id: String = a_id if a_is_red else b_id
		var black_id: String = b_id if a_is_red else a_id
		var rep: Dictionary = _play_one(a_id, b_id, int(gspec["seed"]), a_is_red)
		rep["n"] = int(gspec["n"])
		rep["label"] = str(gspec["label"])
		rep["seed"] = int(gspec["seed"])
		rep["red"] = red_id
		rep["black"] = black_id
		results.append(rep)
		var reached: bool = bool(rep.get("sai_ply20_reached", false))
		print(
			"G%d %s seed=%d plies=%d winner=%s/%s sai_moves_end=%d ply20=%s" % [
				int(gspec["n"]), gspec["label"], int(gspec["seed"]),
				int(rep["plies"]), rep["winner"], rep["end_reason"],
				int(rep.get("sai_moves_end", -1)),
				("Y@plies=%d" % int(rep["sai_ply20"]["plies"])) if reached else "N_early_end"
			]
		)

	var root := {
		"label": "RR_FOUR_REWRITE_V1 補數｜純新 Sai 六局：下滿第20手／終局棋數",
		"version": "rr_four_rewrite_v1_sai_ply20",
		"seed_base": 20461104,
		"sai_rewrite": "SAI_REWRITE_V1",
		"sai_handoff_enabled": false,
		"note": "第20手＝Sai 自己 moves_made 剛到 20（即將第21）那一瞬，非總 ply=20",
		"ai_unchanged": true,
		"web_redeployed": false,
		"menu_unchanged": true,
		"games": results,
		"smoke": "SMOKE_RR_FOUR_REWRITE_V1_SAI_PLY20_OK",
	}
	var fj := FileAccess.open(OUT_JSON, FileAccess.WRITE)
	if fj:
		fj.store_string(JSON.stringify(root, "\t"))
		fj.close()
		print("WROTE ", OUT_JSON)
	_write_md(results)
	_write_log(results)
	print("SMOKE_RR_FOUR_REWRITE_V1_SAI_PLY20_OK")
	quit(0)


func _write_md(results: Array) -> void:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("# RR_FOUR_REWRITE_V1 補數｜純新 Sai 六局棋數（第20手／終局）")
	lines.append("")
	lines.append("定義：**第20手**＝Sai 自己 `moves_made` 剛到 20（即將第21）那一瞬盤面，**不是**總 ply=20。")
	lines.append("純新 Sai＝`SAI_REWRITE_V1`、`handoff_enabled=false`；Grok＝Mid；GPT＝Easy；diff5＝Scaled agr=5。")
	lines.append("未改 AI、未重掛 Web、未改選單。")
	lines.append("")
	lines.append("## 總表")
	lines.append("")
	lines.append("| # | 對局 | seed | 結果 | 步 | Sai滿20? | 第20手 紅明/暗/合 | 第20手 黑明/暗/合 | 終局 紅明/暗/合 | 終局 黑明/暗/合 |")
	lines.append("|---|---|---:|---|---:|:---:|---|---|---|---|")
	for r in results:
		var p20: Dictionary = r.get("sai_ply20", {})
		var reached: bool = bool(r.get("sai_ply20_reached", false))
		var p20_flag: String = "Y（ply=%d mm=%d）" % [int(p20.get("plies", -1)), int(p20.get("sai_moves_made", -1))] if reached else "N（提前終／Sai未滿20）"
		var r20: String = "—"
		var b20: String = "—"
		if reached:
			r20 = _fmt_side_short(p20.get("red", {}))
			b20 = _fmt_side_short(p20.get("black", {}))
		var re: String = _fmt_side_short(r.get("end_red", {}))
		var be: String = _fmt_side_short(r.get("end_black", {}))
		lines.append(
			"| %d | %s | %d | %s/%s | %d | %s | %s | %s | %s | %s |" % [
				int(r["n"]), r["label"], int(r["seed"]),
				r["winner"], r["end_reason"], int(r["plies"]),
				p20_flag, r20, b20, re, be
			]
		)
	lines.append("")
	lines.append("## 第20手兵種明細（Sai moves_made==20）")
	lines.append("")
	lines.append("| # | 對局 | Sai色 | 總ply | 紅明子 | 紅暗 | 黑明子 | 黑暗 |")
	lines.append("|---|---|---|---:|---|---|---|---|")
	for r2 in results:
		if not bool(r2.get("sai_ply20_reached", false)):
			lines.append("| %d | %s | %s | — | （提前終局，無第20手快照） | — | — | — |" % [
				int(r2["n"]), r2["label"], r2.get("sai_side", "?")
			])
			continue
		var p: Dictionary = r2["sai_ply20"]
		var rd: Dictionary = p.get("red", {})
		var bd: Dictionary = p.get("black", {})
		lines.append(
			"| %d | %s | %s | %d | %s | %s | %s | %s |" % [
				int(r2["n"]), r2["label"], r2.get("sai_side", "?"),
				int(p.get("plies", -1)),
				_fmt_counts(rd.get("face", {})),
				_fmt_dark(rd),
				_fmt_counts(bd.get("face", {})),
				_fmt_dark(bd),
			]
		)
	lines.append("")
	lines.append("## 終局兵種明細")
	lines.append("")
	lines.append("| # | 對局 | 結果 | 步 | Sai終手數 | 紅明子 | 紅暗 | 黑明子 | 黑暗 |")
	lines.append("|---|---|---|---:|---:|---|---|---|---|")
	for r3 in results:
		var er: Dictionary = r3.get("end_red", {})
		var eb: Dictionary = r3.get("end_black", {})
		lines.append(
			"| %d | %s | %s/%s | %d | %d | %s | %s | %s | %s |" % [
				int(r3["n"]), r3["label"], r3["winner"], r3["end_reason"],
				int(r3["plies"]), int(r3.get("sai_moves_end", -1)),
				_fmt_counts(er.get("face", {})),
				_fmt_dark(er),
				_fmt_counts(eb.get("face", {})),
				_fmt_dark(eb),
			]
		)
	lines.append("")
	lines.append("兵種鍵：將車馬炮士象卒。暗子括號為引擎可知真實兵種。")
	lines.append("`version=rr_four_rewrite_v1_sai_ply20`；對齊 `Docs/sim_four_rewrite_rr_v1.json` 六局 seed；`ai_unchanged=true`；`web_redeployed=false`。")
	var fm := FileAccess.open(OUT_MD, FileAccess.WRITE)
	if fm:
		fm.store_string("\n".join(lines) + "\n")
		fm.close()
		print("WROTE ", OUT_MD)


func _write_log(results: Array) -> void:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("RR_FOUR_REWRITE_V1_SAI_PLY20 (handoff=false ai_unchanged=true)")
	for r in results:
		var reached: bool = bool(r.get("sai_ply20_reached", false))
		if reached:
			var p: Dictionary = r["sai_ply20"]
			lines.append(
				"G%d %s seed=%d | ply20@plies=%d sai_mm=%d | R明%s 暗%d(%s) | B明%s 暗%d(%s)" % [
					int(r["n"]), r["label"], int(r["seed"]),
					int(p.get("plies", -1)), int(p.get("sai_moves_made", -1)),
					_fmt_counts(p["red"].get("face", {})),
					int(p["red"].get("dark_n", 0)),
					_fmt_counts(p["red"].get("dark_types", {})),
					_fmt_counts(p["black"].get("face", {})),
					int(p["black"].get("dark_n", 0)),
					_fmt_counts(p["black"].get("dark_types", {})),
				]
			)
		else:
			lines.append(
				"G%d %s seed=%d | NO_PLY20 (early end) sai_moves_end=%d" % [
					int(r["n"]), r["label"], int(r["seed"]), int(r.get("sai_moves_end", -1))
				]
			)
		lines.append(
			"  END winner=%s/%s plies=%d | R明%s 暗%d(%s) | B明%s 暗%d(%s)" % [
				r["winner"], r["end_reason"], int(r["plies"]),
				_fmt_counts(r["end_red"].get("face", {})),
				int(r["end_red"].get("dark_n", 0)),
				_fmt_counts(r["end_red"].get("dark_types", {})),
				_fmt_counts(r["end_black"].get("face", {})),
				int(r["end_black"].get("dark_n", 0)),
				_fmt_counts(r["end_black"].get("dark_types", {})),
			]
		)
	lines.append("SMOKE_RR_FOUR_REWRITE_V1_SAI_PLY20_OK")
	var fl := FileAccess.open(OUT_LOG, FileAccess.WRITE)
	if fl:
		fl.store_string("\n".join(lines) + "\n")
		fl.close()
		print("WROTE ", OUT_LOG)


func _fmt_side_short(side_d: Dictionary) -> String:
	if side_d.is_empty():
		return "—"
	var face_n: int = 0
	var face: Dictionary = side_d.get("face", {})
	for k in face.keys():
		face_n += int(face[k])
	var dark_n: int = int(side_d.get("dark_n", 0))
	return "%d/%d/%d" % [face_n, dark_n, face_n + dark_n]


func _fmt_dark(side_d: Dictionary) -> String:
	var n: int = int(side_d.get("dark_n", 0))
	if n <= 0:
		return "0"
	return "%d（%s）" % [n, _fmt_counts(side_d.get("dark_types", {}))]


func _make_ai(tier_id: String, rng: RandomNumberGenerator):
	var t: Dictionary = TIERS[tier_id]
	var kind: String = str(t["kind"])
	if kind == "sai_pure":
		var sai_p := MangqiSaiAi.new(rng)
		sai_p.reset_script()
		sai_p.handoff_enabled = false
		sai_p.handoff_target = "none"
		return sai_p
	if kind == "mid":
		return MangqiMidAi.new(rng)
	if kind == "easy":
		return MangqiEasyAi.new(rng)
	if kind == "scaled":
		return MangqiScaledAi.new(rng, int(t.get("agr", 5)))
	return MangqiEasyAi.new(rng)


func _is_sai(tier_id: String) -> bool:
	return str(TIERS[tier_id]["kind"]) == "sai_pure"


func _is_mid(tier_id: String) -> bool:
	return str(TIERS[tier_id]["kind"]) == "mid"


func _is_scaled(tier_id: String) -> bool:
	return str(TIERS[tier_id]["kind"]) == "scaled"


func _choose(ai, tier_id: String, board: MangqiBoard, side: MangqiPiece.ColorSide, chase: MangqiChaseDelay) -> MangqiMove:
	if _is_sai(tier_id):
		return (ai as MangqiSaiAi).choose_move(board, side, chase)
	if _is_scaled(tier_id):
		return (ai as MangqiScaledAi).choose_move(board, side, chase)
	if _is_mid(tier_id):
		return (ai as MangqiMidAi).choose_move(board, side)
	return (ai as MangqiEasyAi).choose_move(board, side)


func _bump_moves(ai, tier_id: String, n: int) -> void:
	if _is_sai(tier_id):
		(ai as MangqiSaiAi).moves_made = n
	elif _is_mid(tier_id):
		(ai as MangqiMidAi).moves_made = n
	elif _is_scaled(tier_id):
		(ai as MangqiScaledAi).moves_made = n


func _get_moves_made(ai, tier_id: String) -> int:
	if _is_sai(tier_id):
		return (ai as MangqiSaiAi).moves_made
	if _is_mid(tier_id):
		return (ai as MangqiMidAi).moves_made
	if _is_scaled(tier_id):
		return (ai as MangqiScaledAi).moves_made
	return -1


func _set_last_opp(ai, tier_id: String, mv: MangqiMove) -> void:
	if _is_sai(tier_id):
		(ai as MangqiSaiAi).last_opp_move = mv


func _side_pack(board: MangqiBoard, side: MangqiPiece.ColorSide) -> Dictionary:
	var bd: Dictionary = _piece_breakdown(board, side)
	var face_n := 0
	for k in bd["face"].keys():
		face_n += int(bd["face"][k])
	bd["face_n"] = face_n
	bd["total"] = face_n + int(bd["dark_n"])
	return bd


func _snap_both(board: MangqiBoard) -> Dictionary:
	return {
		"red": _side_pack(board, MangqiPiece.ColorSide.RED),
		"black": _side_pack(board, MangqiPiece.ColorSide.BLACK),
	}


func _play_one(a_id: String, b_id: String, seed_g: int, a_is_red: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_g
	var rules := MangqiMatchRules.new()
	rules.start_new_match(rng)

	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = seed_g + 11
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = seed_g + 22
	var ai_a = _make_ai(a_id, rng_a)
	var ai_b = _make_ai(b_id, rng_b)
	var red_id: String = a_id if a_is_red else b_id
	var black_id: String = b_id if a_is_red else a_id
	var red_ai = ai_a if a_is_red else ai_b
	var black_ai = ai_b if a_is_red else ai_a

	var sai_side: String = "red" if _is_sai(red_id) else "black"
	var sai_ai = red_ai if _is_sai(red_id) else black_ai
	var sai_id: String = red_id if _is_sai(red_id) else black_id

	var flips := 0
	var caps := 0
	var quiets := 0
	var guard := 0
	var end_reason := "timeout"
	var noncap_streak := 0
	var last_move: MangqiMove = null
	var ply20_snap: Dictionary = {}
	var ply20_reached := false

	var open_legal: Array = rules.get_legal_moves()
	if open_legal.is_empty():
		return _pack_result(rules, red_id, black_id, MangqiWinCondition.Outcome.NONE, "timeout",
			sai_side, sai_ai, sai_id, false, {}, flips, caps, quiets)

	var open: MangqiMove = open_legal[rng.randi_range(0, open_legal.size() - 1)]
	rules.try_play_move(open)
	last_move = MangqiMove.new(open.from_x, open.from_y, open.to_x, open.to_y, open.is_flip, open.is_capture)
	flips += 1
	guard = 1
	if open.is_flip:
		var revealed: MangqiPiece = rules.board.get_piece(open.from_x, open.from_y)
		if revealed != null:
			if int(revealed.color) == int(MangqiPiece.ColorSide.RED):
				_bump_moves(red_ai, red_id, 1)
			elif int(revealed.color) == int(MangqiPiece.ColorSide.BLACK):
				_bump_moves(black_ai, black_id, 1)
		# 若開局翻已讓 Sai moves_made=1，尚非 20；不 snap

	while rules.get_outcome() == MangqiWinCondition.Outcome.NONE and guard < MAX_PLIES:
		var side: MangqiPiece.ColorSide = rules.side_to_move
		var legal: Array = rules.get_legal_moves()
		if legal.is_empty():
			end_reason = "no_move"
			var opp_win: int = (
				MangqiWinCondition.Outcome.BLACK_WIN
				if side == MangqiPiece.ColorSide.RED
				else MangqiWinCondition.Outcome.RED_WIN
			)
			return _pack_result(rules, red_id, black_id, opp_win, end_reason,
				sai_side, sai_ai, sai_id, ply20_reached, ply20_snap, flips, caps, quiets)

		var is_red_turn: bool = (side == MangqiPiece.ColorSide.RED)
		var cur_ai = red_ai if is_red_turn else black_ai
		var cur_id: String = red_id if is_red_turn else black_id
		_set_last_opp(cur_ai, cur_id, last_move)
		var move: MangqiMove = _choose(cur_ai, cur_id, rules.board, side, rules.chase_delay)
		if move == null:
			end_reason = "no_move"
			var opp_win2: int = (
				MangqiWinCondition.Outcome.BLACK_WIN
				if side == MangqiPiece.ColorSide.RED
				else MangqiWinCondition.Outcome.RED_WIN
			)
			return _pack_result(rules, red_id, black_id, opp_win2, end_reason,
				sai_side, sai_ai, sai_id, ply20_reached, ply20_snap, flips, caps, quiets)
		if not _move_in(legal, move):
			var alt: MangqiMove = null
			for m in legal:
				if m.from_x == move.from_x and m.from_y == move.from_y \
						and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
					alt = m
					break
			move = alt if alt != null else legal[rng.randi_range(0, legal.size() - 1)]
		if not rules.try_play_move(move):
			end_reason = "apply_fail"
			break
		last_move = MangqiMove.new(move.from_x, move.from_y, move.to_x, move.to_y, move.is_flip, move.is_capture)
		if move.is_flip:
			flips += 1
			noncap_streak += 1
		elif move.is_capture:
			caps += 1
			noncap_streak = 0
		else:
			quiets += 1
			noncap_streak += 1
		guard += 1

		# Sai 下滿第20手當下：choose_move 已 ++，moves_made 剛到 20，且本手剛上盤
		if not ply20_reached and _is_sai(cur_id):
			var mm: int = _get_moves_made(cur_ai, cur_id)
			if mm == 20:
				var both: Dictionary = _snap_both(rules.board)
				ply20_snap = {
					"plies": rules.plies_played,
					"sai_moves_made": mm,
					"sai_side": sai_side,
					"red": both["red"],
					"black": both["black"],
				}
				ply20_reached = true

		var rl: int = rules.board.count_pieces(MangqiPiece.ColorSide.RED)
		var bl: int = rules.board.count_pieces(MangqiPiece.ColorSide.BLACK)
		if rl <= 3 and bl <= 3 and noncap_streak >= 60:
			end_reason = "draw"
			return _pack_result(rules, red_id, black_id, MangqiWinCondition.Outcome.DRAW, "draw",
				sai_side, sai_ai, sai_id, ply20_reached, ply20_snap, flips, caps, quiets)

	var out_i: int = rules.get_outcome()
	if out_i == MangqiWinCondition.Outcome.NONE:
		end_reason = "timeout"
	elif rules.lost_by_chase:
		end_reason = "chase"
	elif out_i == MangqiWinCondition.Outcome.DRAW:
		end_reason = "draw"
	else:
		end_reason = "wipe"
	return _pack_result(rules, red_id, black_id, out_i, end_reason,
		sai_side, sai_ai, sai_id, ply20_reached, ply20_snap, flips, caps, quiets)


func _pack_result(rules: MangqiMatchRules, red_id: String, black_id: String, out_i: int, end_reason: String,
		sai_side: String, sai_ai, sai_id: String, ply20_reached: bool, ply20_snap: Dictionary,
		flips: int, caps: int, quiets: int) -> Dictionary:
	var winner := "timeout"
	if out_i == MangqiWinCondition.Outcome.DRAW:
		winner = "draw"
	elif out_i == MangqiWinCondition.Outcome.RED_WIN:
		winner = red_id
	elif out_i == MangqiWinCondition.Outcome.BLACK_WIN:
		winner = black_id
	elif end_reason == "timeout":
		winner = "timeout"
	var both_end: Dictionary = _snap_both(rules.board)
	return {
		"plies": rules.plies_played,
		"winner": winner,
		"end_reason": end_reason,
		"flips": flips,
		"captures": caps,
		"quiets": quiets,
		"sai_side": sai_side,
		"sai_moves_end": _get_moves_made(sai_ai, sai_id),
		"sai_ply20_reached": ply20_reached,
		"sai_ply20": ply20_snap,
		"end_red": both_end["red"],
		"end_black": both_end["black"],
		"red_left": rules.board.count_pieces(MangqiPiece.ColorSide.RED),
		"black_left": rules.board.count_pieces(MangqiPiece.ColorSide.BLACK),
	}


func _piece_breakdown(board: MangqiBoard, side: MangqiPiece.ColorSide) -> Dictionary:
	var order: Array = ["將", "車", "馬", "炮", "士", "象", "卒"]
	var face: Dictionary = {}
	var dark_types: Dictionary = {}
	for nm in order:
		face[nm] = 0
		dark_types[nm] = 0
	var dark_n := 0
	for x in MangqiBoard.WIDTH:
		for y in MangqiBoard.HEIGHT:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null or not p.is_on_board or p.color != side:
				continue
			var nm: String = MangqiPiece.TYPE_NAMES.get(p.type, "?")
			if not p.is_revealed:
				dark_n += 1
				if dark_types.has(nm):
					dark_types[nm] = int(dark_types[nm]) + 1
			else:
				if face.has(nm):
					face[nm] = int(face[nm]) + 1
	return {"face": face, "dark_n": dark_n, "dark_types": dark_types}


func _fmt_counts(d: Dictionary) -> String:
	var order: Array = ["將", "車", "馬", "炮", "士", "象", "卒"]
	var parts: PackedStringArray = PackedStringArray()
	for nm in order:
		var n: int = int(d.get(nm, 0))
		if n > 0:
			parts.append("%s%d" % [nm, n])
	return "".join(parts) if parts.size() > 0 else "—"


func _move_in(legal: Array, move: MangqiMove) -> bool:
	for m in legal:
		if m.from_x == move.from_x and m.from_y == move.from_y \
				and m.to_x == move.to_x and m.to_y == move.to_y and m.is_flip == move.is_flip:
			return true
	return false
