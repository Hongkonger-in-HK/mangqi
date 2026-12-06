## Headless: 超 Sai 對七機｜RR_CHAO_VS_SEVEN_V3 — 超 Sai vs Grok／GPT／DIFF1–5 各2局（先後互換）＝14 局
## 超 Sai＝chao_sai（≥20→DIFF5＋AGGRO_V2＋ANY_CAP_NO_LEAD；首20＝REWRITE_V2）；DIFF5＝Scaled agr=5＋AGGRO_V2＋ANY_CAP；DIFF1–4＝agr=1..4。
## 其他機互不對戰。逼角已撤；AGGRO_V2 gated warn-once＋ANY_CAP 啟用；禁長捉／ChaseDelay 保留。
## 勿改 AI 主幹／勿重掛 Web／不改選單／Elo。SMOKE_RR_CHAO_VS_SEVEN_V3_OK
extends SceneTree

const MAX_PLIES: int = 400
const GAMES_PER_PAIR: int = 2
const OUT_PATH := "/workspace/mangqi-godot/Docs/sim_chao_vs_seven_rr_v3.json"
const LOG_PATH := "/workspace/mangqi-godot/Docs/sim_chao_vs_seven_rr_v3.log"
const ENDGAME_MD_PATH := "/workspace/mangqi-godot/Docs/sim_chao_vs_seven_rr_v3_endgame.md"

## kind: sai_handoff | mid | easy | scaled
## agr: Scaled aggression 1..5（僅 kind=scaled）
const HERO: Dictionary = {
	"id": "chao_sai", "label": "超 Sai", "kind": "sai_handoff", "handoff": "diff5", "agr": 0, "elo": 1550, "alias": "sai_handoff20"
}

const OPPONENTS: Array = [
	{"id": "grok", "label": "純 Grok", "kind": "mid", "handoff": "", "agr": 0, "elo": 1600, "alias": ""},
	{"id": "gpt", "label": "純 GPT", "kind": "easy", "handoff": "", "agr": 0, "elo": 1400, "alias": ""},
	{"id": "diff1", "label": "DIFF1", "kind": "scaled", "handoff": "", "agr": 1, "elo": 1000, "alias": ""},
	{"id": "diff2", "label": "DIFF2", "kind": "scaled", "handoff": "", "agr": 2, "elo": 1150, "alias": ""},
	{"id": "diff3", "label": "DIFF3", "kind": "scaled", "handoff": "", "agr": 3, "elo": 1300, "alias": ""},
	{"id": "diff4", "label": "DIFF4", "kind": "scaled", "handoff": "", "agr": 4, "elo": 1450, "alias": ""},
	{"id": "diff5", "label": "DIFF5", "kind": "scaled", "handoff": "", "agr": 5, "elo": 1550, "alias": "aggro_v2"},
]

## All tiers for lookup（hero + opponents）
const TIERS: Array = [
	HERO,
	{"id": "grok", "label": "純 Grok", "kind": "mid", "handoff": "", "agr": 0, "elo": 1600, "alias": ""},
	{"id": "gpt", "label": "純 GPT", "kind": "easy", "handoff": "", "agr": 0, "elo": 1400, "alias": ""},
	{"id": "diff1", "label": "DIFF1", "kind": "scaled", "handoff": "", "agr": 1, "elo": 1000, "alias": ""},
	{"id": "diff2", "label": "DIFF2", "kind": "scaled", "handoff": "", "agr": 2, "elo": 1150, "alias": ""},
	{"id": "diff3", "label": "DIFF3", "kind": "scaled", "handoff": "", "agr": 3, "elo": 1300, "alias": ""},
	{"id": "diff4", "label": "DIFF4", "kind": "scaled", "handoff": "", "agr": 4, "elo": 1450, "alias": ""},
	{"id": "diff5", "label": "DIFF5", "kind": "scaled", "handoff": "", "agr": 5, "elo": 1550, "alias": "aggro_v2"},
]


func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SIM_CHAO_VS_SEVEN_RR_V2_BEGIN")
	print("RR_CHAO_VS_SEVEN_V3 chao_sai+DIFF5_AGGRO_V2+ANY_CAP CORNER_DRIVE_REVERTED=true AGGRO_V2_WARN_ONCE_GATED=true MAX_PLIES=%d" % MAX_PLIES)
	var _chk := MangqiSaiAi.new(RandomNumberGenerator.new())
	if _chk.handoff_enabled:
		push_error("FAIL default handoff_enabled want false")
		quit(1)
		return
	var _chk_c := MangqiSaiAi.new(RandomNumberGenerator.new())
	_chk_c.reset_script()
	_chk_c.handoff_enabled = true
	_chk_c.handoff_target = "diff5"
	if not _chk_c.handoff_enabled or str(_chk_c.handoff_target) != "diff5":
		push_error("FAIL chao_sai path handoff_enabled/target")
		quit(1)
		return
	print("CHAO_SAI_HANDOFF_DIFF5_OK")
	for agr_want in [1, 2, 3, 4, 5]:
		var _sc := MangqiScaledAi.new(RandomNumberGenerator.new(), agr_want)
		if int(_sc.aggression) != agr_want:
			push_error("FAIL DIFF agr want %d got %d" % [agr_want, int(_sc.aggression)])
			quit(1)
			return
	print("DIFF1_5_AGR_OK agr=1..5")
	var _chk_s := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	print("DIFF5_AGGRO_PATH_OK agr=%d" % int(_chk_s.aggression))

	var stats: Dictionary = {}
	for t in TIERS:
		stats[t["id"]] = {
			"id": t["id"],
			"label": t["label"],
			"kind": t["kind"],
			"handoff": t["handoff"],
			"agr": t["agr"],
			"alias": t["alias"],
			"elo": t["elo"],
			"wins": 0,
			"losses": 0,
			"draws": 0,
			"timeouts": 0,
			"games": 0,
			"win_rate": 0.0,
			"plies_sum": 0,
		}

	var pairs: Array = []
	var pair_idx: int = 0
	var seed_base: int = 206611053
	var a: Dictionary = HERO
	for b in OPPONENTS:
		var pair_games: Array = []
		for g in GAMES_PER_PAIR:
			var a_is_red: bool = (g % 2 == 0)
			var seed_g: int = seed_base + pair_idx * 200 + g * 97
			var rep := _play_one(str(a["id"]), str(b["id"]), seed_g, a_is_red)
			rep["red"] = a["id"] if a_is_red else b["id"]
			rep["black"] = b["id"] if a_is_red else a["id"]
			rep["pair"] = "%s_vs_%s" % [a["id"], b["id"]]
			rep["chao_is_red"] = a_is_red
			pair_games.append(rep)
			_accumulate(stats, str(a["id"]), str(b["id"]), rep)
			print(
				"P%d G%d %s(R) vs %s(B) seed=%d plies=%d winner=%s reason=%s" % [
					pair_idx + 1, g + 1,
					rep["red"], rep["black"], seed_g,
					rep["plies"], rep["winner"], rep["end_reason"]
				]
			)
		var a_w := 0
		var b_w := 0
		var draws_p := 0
		var timeouts_p := 0
		var plies_sum_p := 0
		for pg in pair_games:
			plies_sum_p += int(pg["plies"])
			var ww: String = str(pg["winner"])
			if ww == "timeout":
				timeouts_p += 1
			elif ww == "draw":
				draws_p += 1
			elif ww == str(a["id"]):
				a_w += 1
			elif ww == str(b["id"]):
				b_w += 1
			else:
				timeouts_p += 1
		var avg_p: float = float(plies_sum_p) / float(pair_games.size()) if pair_games.size() > 0 else 0.0
		var pair_summary := {
			"a": a["id"],
			"b": b["id"],
			"a_label": a["label"],
			"b_label": b["label"],
			"a_wins": a_w,
			"b_wins": b_w,
			"draws": draws_p,
			"timeouts": timeouts_p,
			"chao_w": a_w,
			"opp_w": b_w,
			"chao_vs_opp": "%d-%d-%d-%d" % [a_w, b_w, draws_p, timeouts_p],
			"avg_plies": avg_p,
			"games": pair_games,
		}
		pairs.append(pair_summary)
		print(
			"PAIR_DONE %s vs %s  CHAO_W-OPP_W-D-T=%d-%d-%d-%d avg_plies=%.1f" % [
				a["label"], b["label"], a_w, b_w, draws_p, timeouts_p, avg_p
			]
		)
		pair_idx += 1

	for tid in stats.keys():
		var s: Dictionary = stats[tid]
		var played: int = int(s["games"])
		if played > 0:
			var decided: int = int(s["wins"]) + int(s["losses"]) + int(s["draws"])
			if decided > 0:
				s["win_rate"] = float(s["wins"]) / float(decided)
			else:
				s["win_rate"] = 0.0
			s["avg_plies"] = float(s["plies_sum"]) / float(played)
		else:
			s["avg_plies"] = 0.0

	var ranking: Array = _rank(stats)

	var win_games := 0
	var draw_games := 0
	var timeout_games: int = 0
	for ps_x in pairs:
		for g_x in ps_x["games"]:
			var ww2: String = str(g_x["winner"])
			if ww2 == "timeout" or str(g_x["end_reason"]) == "timeout":
				timeout_games += 1
			elif ww2 == "draw":
				draw_games += 1
			else:
				win_games += 1
	var total_games_n: int = pair_idx * GAMES_PER_PAIR
	var timeout_rate: float = float(timeout_games) / float(total_games_n) if total_games_n > 0 else 0.0

	var hero_vs: Dictionary = {}
	for ps in pairs:
		hero_vs[str(ps["b"])] = {
			"opp": ps["b"],
			"opp_label": ps["b_label"],
			"W": ps["a_wins"],
			"L": ps["b_wins"],
			"D": ps["draws"],
			"T": ps["timeouts"],
			"W-L-D-T": ps["chao_vs_opp"],
			"avg_plies": ps["avg_plies"],
		}

	var root := {
		"label": "超 Sai 對七機 RR V3（Grok／GPT／DIFF1–5；DIFF5_AGGRO_V2＋ANY_CAP_NO_LEAD；REWRITE_V2 首20）",
		"version": "rr_chao_vs_seven_v3",
		"tag": "RR_CHAO_VS_SEVEN_V3",
		"seed_base": seed_base,
		"endgame_corner_drive": false,
		"corner_drive_scaled_only": false,
		"corner_drive_reverted": true,
		"mid_easy_corner": false,
		"diff5_chase_warn_once": false,
		"diff5_aggro_v2": true,
		"diff5_aggro_v2_warn_once_gated": true,
		"diff5_any_cap_during_chase": true,
		"diff5_any_cap_no_lead": true,
		"diff5_eat_chariot_before_chase": true,
		"diff5_aggro_v1": true,
		"handoff_moves": 20,
		"sai_handoff_enabled_default": false,
		"sai_rewrite": "SAI_REWRITE_V2",
		"chao_sai": "handoff20→DIFF5+AGGRO_V2+ANY_CAP_NO_LEAD",
		"hero": HERO,
		"opponents": OPPONENTS,
		"tiers": TIERS,
		"games_per_pair": GAMES_PER_PAIR,
		"total_pairs": pair_idx,
		"total_games": pair_idx * GAMES_PER_PAIR,
		"max_plies": MAX_PLIES,
		"overview": {
			"wins": win_games,
			"draws": draw_games,
			"timeouts": timeout_games,
		},
		"hero_vs_opp": hero_vs,
		"stats": stats,
		"pairs": pairs,
		"ranking": ranking,
		"timeout_games": timeout_games,
		"timeout_rate": timeout_rate,
		"smoke": "SMOKE_RR_CHAO_VS_SEVEN_V3_OK",
		"smoke_label": "SMOKE_RR_CHAO_VS_SEVEN_V3_OK",
		"ai_code_unchanged": false,
		"web_redeployed": false,
		"menu_unchanged": true,
		"elo_unchanged": true,
	}
	var f := FileAccess.open(OUT_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(root, "\t"))
		f.close()
		print("WROTE ", OUT_PATH)
	else:
		push_error("FAIL write " + OUT_PATH)
	_write_endgame_md(pairs)

	var log_lines: PackedStringArray = PackedStringArray()
	log_lines.append("超 Sai 對七機 RR V3 (chao_sai vs grok/gpt/diff1-5 aggro_v2=true any_cap=true any_cap_no_lead=true warn_once_gated=true corner_reverted=true seed_base=%d)" % seed_base)
	log_lines.append("games_per_pair=%d total_games=%d overview W/D/T=%d/%d/%d" % [
		GAMES_PER_PAIR, total_games_n, win_games, draw_games, timeout_games
	])
	log_lines.append("--- PAIRS (chao W-L-D-T vs opp) ---")
	for ps in pairs:
		log_lines.append(
			"%s vs %s  CHAO_W-OPP_W-D-T=%d-%d-%d-%d avg_plies=%.1f" % [
				ps["a_label"], ps["b_label"],
				ps["a_wins"], ps["b_wins"], ps["draws"], ps["timeouts"], ps["avg_plies"]
			]
		)
	log_lines.append("--- GAMES ---")
	for ps in pairs:
		var gi := 0
		for pg in ps["games"]:
			gi += 1
			log_lines.append(
				"%s G%d R=%s B=%s chao_red=%s winner=%s reason=%s plies=%d" % [
					ps["a"] + "_vs_" + ps["b"], gi,
					pg.get("red", "?"), pg.get("black", "?"),
					str(pg.get("chao_is_red", "?")),
					pg["winner"], pg["end_reason"], pg["plies"],
				]
			)
	log_lines.append("--- ENDGAME PIECES ---")
	for ps in pairs:
		var gi2 := 0
		for pg in ps["games"]:
			gi2 += 1
			log_lines.append(
				"%s G%d R=%s B=%s winner=%s plies=%d | R明%s 暗%d(%s) | B明%s 暗%d(%s)" % [
					ps["a"] + "_vs_" + ps["b"], gi2,
					pg.get("red", "?"), pg.get("black", "?"),
					pg["winner"], pg["plies"],
					_fmt_counts(pg.get("red_face", {})),
					int(pg.get("red_dark", 0)),
					_fmt_counts(pg.get("red_dark_types", {})),
					_fmt_counts(pg.get("black_face", {})),
					int(pg.get("black_dark", 0)),
					_fmt_counts(pg.get("black_dark_types", {})),
				]
			)
	log_lines.append("--- STATS ---")
	for tid in ranking:
		var sL: Dictionary = stats[tid]
		log_lines.append(
			"%s (%s): W-L-D-T=%d-%d-%d-%d games=%d win_rate=%.3f avg_plies=%.1f" % [
				sL["label"], tid,
				sL["wins"], sL["losses"], sL["draws"], sL["timeouts"],
				sL["games"], sL["win_rate"], sL["avg_plies"]
			]
		)
	log_lines.append("--- RANKING ---")
	log_lines.append(str(ranking))
	log_lines.append("SMOKE_RR_CHAO_VS_SEVEN_V3_OK")
	var fl := FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if fl:
		fl.store_string("\n".join(log_lines) + "\n")
		fl.close()
		print("WROTE ", LOG_PATH)

	print("--- OVERVIEW W/D/T=%d/%d/%d ---" % [win_games, draw_games, timeout_games])
	print("--- PAIRS (chao W-OPP_W-D-T) ---")
	for ps2 in pairs:
		print(
			"%s vs %s  CHAO_W-OPP_W-D-T=%d-%d-%d-%d avg_plies=%.1f" % [
				ps2["a_label"], ps2["b_label"],
				ps2["a_wins"], ps2["b_wins"], ps2["draws"], ps2["timeouts"], ps2["avg_plies"]
			]
		)
	print("--- STATS ---")
	for tid2 in ranking:
		var s2: Dictionary = stats[tid2]
		print(
			"%s (%s): W-L-D-T=%d-%d-%d-%d games=%d win_rate=%.3f avg_plies=%.1f" % [
				s2["label"], tid2,
				s2["wins"], s2["losses"], s2["draws"], s2["timeouts"],
				s2["games"], s2["win_rate"], s2["avg_plies"]
			]
		)
	print("--- RANKING ---")
	print(ranking)
	print("SMOKE_RR_CHAO_VS_SEVEN_V3_OK")
	quit(0)


func _write_endgame_md(pairs: Array) -> void:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("# 超 Sai 對七機 RR V3 終盤棋（Grok／GPT／DIFF1–5；ANY_CAP_NO_LEAD）")
	lines.append("")
	lines.append("| # | 對局 | 結果 | 步 | 紅明子 | 紅暗 | 黑明子 | 黑暗 |")
	lines.append("|---|---|---|---:|---|---|---|---|")
	var n := 0
	for ps in pairs:
		var gi := 0
		for pg in ps["games"]:
			gi += 1
			n += 1
			var red_dark_n: int = int(pg.get("red_dark", 0))
			var black_dark_n: int = int(pg.get("black_dark", 0))
			var red_dark_s: String = str(red_dark_n)
			if red_dark_n > 0:
				red_dark_s = "%d（%s）" % [red_dark_n, _fmt_counts(pg.get("red_dark_types", {}))]
			var black_dark_s: String = str(black_dark_n)
			if black_dark_n > 0:
				black_dark_s = "%d（%s）" % [black_dark_n, _fmt_counts(pg.get("black_dark_types", {}))]
			lines.append(
				"| %d | %s vs %s G%d（R=%s B=%s） | %s/%s | %d | %s | %s | %s | %s |" % [
					n, ps["a_label"], ps["b_label"], gi,
					pg.get("red", "?"), pg.get("black", "?"),
					pg["winner"], pg["end_reason"], int(pg["plies"]),
					_fmt_counts(pg.get("red_face", {})),
					red_dark_s,
					_fmt_counts(pg.get("black_face", {})),
					black_dark_s,
				]
			)
	lines.append("")
	lines.append("兵種鍵：將車馬炮士象卒。暗子括號為引擎可知真實兵種。")
	lines.append("`version=rr_chao_vs_seven_v3`／`RR_CHAO_VS_SEVEN_V3`；超 Sai＝chao_sai handoff20→DIFF5+AGGRO_V2+ANY_CAP_NO_LEAD；DIFF1–5＝Scaled agr=1..5（DIFF5+AGGRO_V2+ANY_CAP_NO_LEAD）；`diff5_any_cap_during_chase=true`；`diff5_any_cap_no_lead=true`；`diff5_chase_warn_once=false`；`corner_drive_reverted=true`；`web_redeployed=false`；seed_base=206611053；未重掛 Web／未改 AI 主幹／未改選單。")
	var fm := FileAccess.open(ENDGAME_MD_PATH, FileAccess.WRITE)
	if fm:
		fm.store_string("\n".join(lines) + "\n")
		fm.close()
		print("WROTE ", ENDGAME_MD_PATH)

func _accumulate(stats: Dictionary, a_id: String, b_id: String, rep: Dictionary) -> void:
	var w: String = str(rep["winner"])
	stats[a_id]["games"] += 1
	stats[b_id]["games"] += 1
	stats[a_id]["plies_sum"] += int(rep["plies"])
	stats[b_id]["plies_sum"] += int(rep["plies"])
	if w == "timeout":
		stats[a_id]["timeouts"] += 1
		stats[b_id]["timeouts"] += 1
		return
	if w == "draw":
		stats[a_id]["draws"] += 1
		stats[b_id]["draws"] += 1
		return
	if w == a_id:
		stats[a_id]["wins"] += 1
		stats[b_id]["losses"] += 1
	elif w == b_id:
		stats[b_id]["wins"] += 1
		stats[a_id]["losses"] += 1
	else:
		stats[a_id]["timeouts"] += 1
		stats[b_id]["timeouts"] += 1

func _rank(stats: Dictionary) -> Array:
	var ids: Array = stats.keys()
	ids.sort_custom(func(x, y):
		var sx: Dictionary = stats[x]
		var sy: Dictionary = stats[y]
		if int(sx["wins"]) != int(sy["wins"]):
			return int(sx["wins"]) > int(sy["wins"])
		if float(sx["win_rate"]) != float(sy["win_rate"]):
			return float(sx["win_rate"]) > float(sy["win_rate"])
		if int(sx["losses"]) != int(sy["losses"]):
			return int(sx["losses"]) < int(sy["losses"])
		if int(sx["timeouts"]) != int(sy["timeouts"]):
			return int(sx["timeouts"]) < int(sy["timeouts"])
		return int(sx["elo"]) > int(sy["elo"])
	)
	return ids

func _tier(tier_id: String) -> Dictionary:
	for t in TIERS:
		if str(t["id"]) == tier_id:
			return t
	return TIERS[0]

func _make_ai(tier_id: String, rng: RandomNumberGenerator):
	var t: Dictionary = _tier(tier_id)
	var kind: String = str(t["kind"])
	if kind == "sai_handoff":
		var sai := MangqiSaiAi.new(rng)
		sai.reset_script()
		sai.handoff_enabled = true
		sai.handoff_target = str(t["handoff"])
		return sai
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
		return MangqiScaledAi.new(rng, int(t["agr"]))
	return MangqiEasyAi.new(rng)

func _is_sai(tier_id: String) -> bool:
	var k: String = str(_tier(tier_id)["kind"])
	return k == "sai_handoff" or k == "sai_pure"

func _is_mid(tier_id: String) -> bool:
	return str(_tier(tier_id)["kind"]) == "mid"

func _is_scaled(tier_id: String) -> bool:
	return str(_tier(tier_id)["kind"]) == "scaled"

func _choose(ai, tier_id: String, board: MangqiBoard, side: MangqiPiece.ColorSide, chase: MangqiChaseDelay) -> MangqiMove:
	if _is_sai(tier_id):
		return (ai as MangqiSaiAi).choose_move(board, side, chase)
	if _is_scaled(tier_id):
		return (ai as MangqiScaledAi).choose_move(board, side, chase)
	# Mid／Easy：無 chase 參數（禁長捉僅 Sai／Scaled 路徑）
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

func _set_last_opp(ai, tier_id: String, mv: MangqiMove) -> void:
	if _is_sai(tier_id):
		(ai as MangqiSaiAi).last_opp_move = mv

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

	var flips := 0
	var caps := 0
	var quiets := 0
	var guard := 0
	var end_reason := "timeout"
	var noncap_streak := 0
	var last_move: MangqiMove = null

	var open_legal: Array = rules.get_legal_moves()
	if open_legal.is_empty():
		return _pack(rules, red_id, black_id, MangqiWinCondition.Outcome.NONE, "timeout", false, 0, 0, 0)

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
			return _pack(rules, red_id, black_id, opp_win, end_reason, false, flips, caps, quiets)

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
			return _pack(rules, red_id, black_id, opp_win2, end_reason, false, flips, caps, quiets)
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
		var rl: int = rules.board.count_pieces(MangqiPiece.ColorSide.RED)
		var bl: int = rules.board.count_pieces(MangqiPiece.ColorSide.BLACK)
		if rl <= 3 and bl <= 3 and noncap_streak >= 60:
			end_reason = "draw"
			return _pack(rules, red_id, black_id, MangqiWinCondition.Outcome.DRAW, "draw", false, flips, caps, quiets)

	var out_i: int = rules.get_outcome()
	if out_i == MangqiWinCondition.Outcome.NONE:
		end_reason = "timeout"
	elif rules.lost_by_chase:
		end_reason = "chase"
	elif out_i == MangqiWinCondition.Outcome.DRAW:
		end_reason = "draw"
	else:
		end_reason = "wipe"
	return _pack(rules, red_id, black_id, out_i, end_reason, rules.lost_by_chase, flips, caps, quiets)

func _pack(rules: MangqiMatchRules, red_id: String, black_id: String, out_i: int, end_reason: String,
		lost_by_chase: bool, flips: int, caps: int, quiets: int) -> Dictionary:
	var winner := "timeout"
	if out_i == MangqiWinCondition.Outcome.DRAW:
		winner = "draw"
	elif out_i == MangqiWinCondition.Outcome.RED_WIN:
		winner = red_id
	elif out_i == MangqiWinCondition.Outcome.BLACK_WIN:
		winner = black_id
	elif end_reason == "timeout":
		winner = "timeout"
	var red_bd: Dictionary = _piece_breakdown(rules.board, MangqiPiece.ColorSide.RED)
	var black_bd: Dictionary = _piece_breakdown(rules.board, MangqiPiece.ColorSide.BLACK)
	return {
		"plies": rules.plies_played,
		"winner": winner,
		"end_reason": end_reason,
		"lost_by_chase": lost_by_chase,
		"flips": flips,
		"captures": caps,
		"quiets": quiets,
		"red_left": rules.board.count_pieces(MangqiPiece.ColorSide.RED),
		"black_left": rules.board.count_pieces(MangqiPiece.ColorSide.BLACK),
		"dark_left": MangqiAiEval.count_dark(rules.board),
		"red_face": red_bd["face"],
		"black_face": black_bd["face"],
		"red_dark": red_bd["dark_n"],
		"black_dark": black_bd["dark_n"],
		"red_dark_types": red_bd["dark_types"],
		"black_dark_types": black_bd["dark_types"],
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
