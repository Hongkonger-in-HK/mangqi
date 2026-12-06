## Headless: ~10 games AI vs AI for 立體盲棋; collect stats + quality flags.
extends SceneTree

const GAMES: int = 10
const MAX_PLIES: int = 500

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SIM_STACK_AI_BEGIN games=", GAMES)
	var results: Array = []
	var total_kinds := {"FLIP": 0, "DESCEND": 0, "CAPTURE": 0, "STEP": 0, "VCAPTURE": 0}
	var quality := {
		"missed_capture_for_step": 0,
		"missed_vcapture": 0,
		"flip_while_capture": 0,
		"step_on_stronger_enemy_low2": 0,
		"capture_when_better_available": 0,
		"suicide_step_equal_leave": 0,
		"plies_sum": 0,
		"red_wins": 0,
		"black_wins": 0,
		"draws": 0,
		"timeouts": 0,
		"wipe_wins": 0,
		"no_move_wins": 0,
	}
	var sample_notes: Array = []

	for g in GAMES:
		var seed_g: int = 5100 + g * 97
		var report := _play_one(seed_g, total_kinds, quality)
		results.append(report)
		print("GAME ", g + 1, " seed=", seed_g,
			" plies=", report["plies"],
			" outcome=", report["outcome_name"],
			" msg=", report["last_message"],
			" caps=", report["captures"],
			" vcaps=", report["vcaptures"],
			" steps=", report["steps"],
			" flips=", report["flips"],
			" flags=", report["flags"])
		if sample_notes.size() < 6 and report["notes"].size() > 0:
			for n in report["notes"]:
				if sample_notes.size() >= 6:
					break
				sample_notes.append("G%d: %s" % [g + 1, n])

	print("--- SUMMARY ---")
	print("red_wins=", quality["red_wins"], " black_wins=", quality["black_wins"],
		" draws=", quality["draws"], " timeouts=", quality["timeouts"])
	print("avg_plies=", float(quality["plies_sum"]) / float(GAMES))
	print("kinds=", total_kinds)
	print("quality_flags=", quality)
	print("SAMPLE_NOTES:")
	for n in sample_notes:
		print("  ", n)

	# Also: current AI vs pure-random to see if priority helps
	var vs_rand := {"ai_wins": 0, "rand_wins": 0, "draws": 0, "avg_plies": 0.0}
	var plies_vr := 0
	for g in 10:
		var r := _play_ai_vs_random(6100 + g * 53)
		plies_vr += int(r["plies"])
		match int(r["winner"]):
			1:
				vs_rand["ai_wins"] += 1
			2:
				vs_rand["rand_wins"] += 1
			_:
				vs_rand["draws"] += 1
	vs_rand["avg_plies"] = float(plies_vr) / 10.0
	print("AI_VS_RANDOM ", vs_rand)

	# Dump JSON-ish for report
	var out_path := "/workspace/mangqi-godot/Docs/sim_stack_ai_selfplay.json"
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f:
		f.store_string("{\n")
		f.store_string("\"games\": %d,\n" % GAMES)
		f.store_string("\"red_wins\": %d,\n" % quality["red_wins"])
		f.store_string("\"black_wins\": %d,\n" % quality["black_wins"])
		f.store_string("\"draws\": %d,\n" % quality["draws"])
		f.store_string("\"timeouts\": %d,\n" % quality["timeouts"])
		f.store_string("\"avg_plies\": %.1f,\n" % (float(quality["plies_sum"]) / float(GAMES)))
		f.store_string("\"kinds\": %s,\n" % JSON.stringify(total_kinds))
		f.store_string("\"quality\": %s,\n" % JSON.stringify(quality))
		f.store_string("\"ai_vs_random\": %s,\n" % JSON.stringify(vs_rand))
		f.store_string("\"sample_notes\": %s\n" % JSON.stringify(sample_notes))
		f.store_string("}\n")
		f.close()
		print("WROTE ", out_path)

	print("SIM_STACK_AI_OK")
	quit(0)

func _play_one(seed_g: int, total_kinds: Dictionary, quality: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_g
	var rules := MangqiStackRules.new()
	rules.start_new(rng)
	var ai := MangqiStackAi.new()
	ai.rng.seed = seed_g + 1
	var counts := {"FLIP": 0, "DESCEND": 0, "CAPTURE": 0, "STEP": 0, "VCAPTURE": 0}
	var flags := {
		"missed_capture_for_step": 0,
		"missed_vcapture": 0,
		"flip_while_capture": 0,
		"step_on_stronger_enemy_low2": 0,
		"suicide_step_equal_leave": 0,
	}
	var notes: Array = []
	var guard := 0
	while not rules.is_finished() and guard < MAX_PLIES:
		var moves: Array = rules.get_legal_moves()
		var mv: MangqiStackMove = ai.choose_move(rules)
		if mv == null:
			break
		_analyze_choice(rules, moves, mv, flags, notes, guard)
		if not rules.try_apply(mv):
			notes.append("FAIL_APPLY ply=%d kind=%s" % [guard, mv.label()])
			break
		var kn := _kind_name(mv.kind)
		counts[kn] += 1
		total_kinds[kn] += 1
		guard += 1

	quality["plies_sum"] += rules.plies_played
	for k in flags.keys():
		quality[k] += flags[k]

	var outcome_name := "NONE"
	match rules.outcome:
		MangqiWinCondition.Outcome.RED_WIN:
			outcome_name = "RED_WIN"
			quality["red_wins"] += 1
		MangqiWinCondition.Outcome.BLACK_WIN:
			outcome_name = "BLACK_WIN"
			quality["black_wins"] += 1
		MangqiWinCondition.Outcome.DRAW:
			outcome_name = "DRAW"
			quality["draws"] += 1
		_:
			outcome_name = "TIMEOUT"
			quality["timeouts"] += 1
	if "吃光" in rules.last_message:
		quality["wipe_wins"] += 1
	elif "無合法著" in rules.last_message:
		quality["no_move_wins"] += 1

	return {
		"plies": rules.plies_played,
		"outcome_name": outcome_name,
		"last_message": rules.last_message,
		"captures": counts["CAPTURE"],
		"vcaptures": counts["VCAPTURE"],
		"steps": counts["STEP"],
		"flips": counts["FLIP"],
		"descends": counts["DESCEND"],
		"flags": flags,
		"notes": notes,
	}

func _play_ai_vs_random(seed_g: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_g
	var rules := MangqiStackRules.new()
	rules.start_new(rng)
	var ai := MangqiStackAi.new()
	ai.rng.seed = seed_g + 11
	var rand_ai_rng := RandomNumberGenerator.new()
	rand_ai_rng.seed = seed_g + 22
	# After color assign: RED uses current AI, BLACK uses pure random
	var guard := 0
	while not rules.is_finished() and guard < MAX_PLIES:
		var mv: MangqiStackMove = null
		if not rules.color_assigned or rules.side_to_move == MangqiPiece.ColorSide.RED:
			mv = ai.choose_move(rules)
		else:
			var moves: Array = rules.get_legal_moves()
			if moves.is_empty():
				break
			mv = moves[rand_ai_rng.randi_range(0, moves.size() - 1)] as MangqiStackMove
		if mv == null:
			break
		if not rules.try_apply(mv):
			break
		guard += 1
	var winner := 0
	if rules.outcome == MangqiWinCondition.Outcome.RED_WIN:
		winner = 1
	elif rules.outcome == MangqiWinCondition.Outcome.BLACK_WIN:
		winner = 2
	elif rules.outcome == MangqiWinCondition.Outcome.DRAW:
		winner = 0
	else:
		winner = 0
	return {"plies": rules.plies_played, "winner": winner, "msg": rules.last_message}

func _kind_name(k: int) -> String:
	match k:
		MangqiStackMove.Kind.FLIP:
			return "FLIP"
		MangqiStackMove.Kind.DESCEND:
			return "DESCEND"
		MangqiStackMove.Kind.CAPTURE:
			return "CAPTURE"
		MangqiStackMove.Kind.STEP:
			return "STEP"
		MangqiStackMove.Kind.VCAPTURE:
			return "VCAPTURE"
		_:
			return "FLIP"

func _analyze_choice(rules: MangqiStackRules, moves: Array, chosen: MangqiStackMove, flags: Dictionary, notes: Array, ply: int) -> void:
	var has_cap := false
	var has_vcap := false
	var dual_targets: Dictionary = {}  # "x,y" -> {cap:bool, step:bool}
	for m in moves:
		var mv := m as MangqiStackMove
		if mv.kind == MangqiStackMove.Kind.CAPTURE or mv.kind == MangqiStackMove.Kind.VCAPTURE:
			has_cap = true
		if mv.kind == MangqiStackMove.Kind.VCAPTURE:
			has_vcap = true
		if mv.kind == MangqiStackMove.Kind.CAPTURE or mv.kind == MangqiStackMove.Kind.STEP:
			var key := "%d,%d->%d,%d" % [mv.from_x, mv.from_y, mv.to_x, mv.to_y]
			if not dual_targets.has(key):
				dual_targets[key] = {"cap": false, "step": false}
			if mv.kind == MangqiStackMove.Kind.CAPTURE:
				dual_targets[key]["cap"] = true
			else:
				dual_targets[key]["step"] = true

	if chosen.kind == MangqiStackMove.Kind.FLIP and has_cap:
		flags["flip_while_capture"] += 1
		if notes.size() < 3:
			notes.append("ply%d 有吃可選卻翻棋" % ply)

	if has_vcap and chosen.kind != MangqiStackMove.Kind.VCAPTURE and chosen.kind != MangqiStackMove.Kind.CAPTURE:
		# Only flag if they ignored ALL captures including vcap for non-capture
		var ignored := true
		if chosen.kind == MangqiStackMove.Kind.CAPTURE:
			ignored = false
		if ignored:
			if chosen.kind == MangqiStackMove.Kind.STEP \
					or chosen.kind == MangqiStackMove.Kind.DESCEND \
					or chosen.kind == MangqiStackMove.Kind.FLIP:
				flags["missed_vcapture"] += 1

	var ckey := "%d,%d->%d,%d" % [chosen.from_x, chosen.from_y, chosen.to_x, chosen.to_y]
	if dual_targets.has(ckey):
		var d = dual_targets[ckey]
		if d["cap"] and d["step"] and chosen.kind == MangqiStackMove.Kind.STEP:
			flags["missed_capture_for_step"] += 1
			flags["suicide_step_equal_leave"] += 1
			if notes.size() < 4:
				var victim: MangqiPiece = rules.board.top_at(chosen.to_x, chosen.to_y)
				var vname := victim.display_name() if victim != null else "?"
				notes.append("ply%d 雙選踏留敵 %s 未吃" % [ply, vname])

	# STEP onto low-2 stronger enemy (legal but often bad — bury yourself on strong piece)
	if chosen.kind == MangqiStackMove.Kind.STEP:
		var src_h: int = rules.board.height_at(chosen.from_x, chosen.from_y)
		var dest_h: int = rules.board.height_at(chosen.to_x, chosen.to_y)
		var dest_top: MangqiPiece = rules.board.top_at(chosen.to_x, chosen.to_y)
		var mover: MangqiPiece = rules.board.top_at(chosen.from_x, chosen.from_y)
		if dest_top != null and dest_top.is_revealed and mover != null and mover.is_revealed \
				and dest_top.color != mover.color and dest_h <= src_h - 2:
			if MangqiCaptureRules.get_rank(dest_top.type) < MangqiCaptureRules.get_rank(mover.type):
				# enemy stronger (lower rank number)
				flags["step_on_stronger_enemy_low2"] += 1
				if notes.size() < 5:
					notes.append("ply%d 低2踏上更強敵 %s" % [ply, dest_top.display_name()])
