## Deeper quality: capture value blindness, post-move hang, flip timing.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _piece_val(t: int) -> int:
	# lower type enum = stronger; mirror classic-ish
	if t == MangqiPiece.Type.GENERAL:
		return 100
	if t == MangqiPiece.Type.ADVISOR:
		return 50
	if t == MangqiPiece.Type.ELEPHANT:
		return 40
	if t == MangqiPiece.Type.HORSE:
		return 30
	if t == MangqiPiece.Type.CHARIOT:
		return 45
	if t == MangqiPiece.Type.CANNON:
		return 35
	if t == MangqiPiece.Type.SOLDIER:
		return 15
	return 10

func _run() -> void:
	print("SIM_STACK_QUALITY_BEGIN")
	var stats := {
		"captures": 0,
		"suboptimal_capture": 0,  # chose capture worth < best available - 20
		"value_left_on_table": 0,
		"moves_after_which_hung": 0,
		"checked_nonflip": 0,
		"early_flip_ok": 0,
		"late_useless_flip": 0,
		"descend_loops_suspect": 0,
	}
	var examples: Array = []
	for g in 10:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1000 + g * 97
		var rules := MangqiStackRules.new()
		rules.start_new(rng)
		var ai := MangqiStackAi.new()
		ai.rng.seed = 1000 + g * 97 + 1
		var recent_descends := 0
		var guard := 0
		while not rules.is_finished() and guard < 500:
			var moves: Array = rules.get_legal_moves()
			var chosen: MangqiStackMove = ai.choose_move(rules)
			if chosen == null:
				break
			# Capture optimality
			if chosen.kind == MangqiStackMove.Kind.CAPTURE or chosen.kind == MangqiStackMove.Kind.VCAPTURE:
				stats["captures"] += 1
				var best_v := -1
				var chose_v := 0
				for m in moves:
					var mv := m as MangqiStackMove
					if mv.kind != MangqiStackMove.Kind.CAPTURE and mv.kind != MangqiStackMove.Kind.VCAPTURE:
						continue
					var v := _capture_value(rules, mv)
					if v > best_v:
						best_v = v
					if mv.kind == chosen.kind and mv.from_x == chosen.from_x and mv.from_y == chosen.from_y \
							and mv.to_x == chosen.to_x and mv.to_y == chosen.to_y:
						chose_v = v
				if best_v - chose_v >= 20:
					stats["suboptimal_capture"] += 1
					stats["value_left_on_table"] += best_v - chose_v
					if examples.size() < 8:
						examples.append("G%d ply%d 吃子價值 %d < 最佳 %d" % [g + 1, guard, chose_v, best_v])

			# Hang after quiet/capture move: opponent can capture our just-moved top
			if chosen.kind != MangqiStackMove.Kind.FLIP:
				stats["checked_nonflip"] += 1
				var side_before = rules.side_to_move
				var tx = chosen.to_x
				var ty = chosen.to_y
				if chosen.kind == MangqiStackMove.Kind.VCAPTURE:
					tx = chosen.from_x
					ty = chosen.from_y
				# clone via replay is heavy; instead apply, check opp caps landing on tx,ty, undo by restart—skip undo
				# Lightweight: peek opponent captures targeting destination after apply using a fork
				var fork := _fork_rules(rules)
				if fork.try_apply(MangqiStackMove.new(chosen.kind, chosen.from_x, chosen.from_y, chosen.to_x, chosen.to_y)):
					var opp_moves: Array = fork.get_legal_moves()
					for om in opp_moves:
						var o := om as MangqiStackMove
						if (o.kind == MangqiStackMove.Kind.CAPTURE or o.kind == MangqiStackMove.Kind.VCAPTURE) \
								and o.to_x == tx and o.to_y == ty:
							stats["moves_after_which_hung"] += 1
							if examples.size() < 12:
								examples.append("G%d ply%d 著後被反吃@%d,%d kind=%s" % [g + 1, guard, tx, ty, chosen.label()])
							break

			# Flip timing
			var dark := _count_dark_tops(rules)
			if chosen.kind == MangqiStackMove.Kind.FLIP:
				if dark <= 4 and _has_any_capture(moves):
					stats["late_useless_flip"] += 1
				elif dark >= 20:
					stats["early_flip_ok"] += 1

			if chosen.kind == MangqiStackMove.Kind.DESCEND:
				recent_descends += 1
				if recent_descends >= 12:
					stats["descend_loops_suspect"] += 1
					recent_descends = 0
			else:
				recent_descends = 0

			if not rules.try_apply(chosen):
				break
			guard += 1

	print("STATS ", stats)
	print("EXAMPLES:")
	for e in examples:
		print("  ", e)
	var f := FileAccess.open("/workspace/mangqi-godot/Docs/sim_stack_ai_quality.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"stats": stats, "examples": examples}))
		f.close()
	print("SIM_STACK_QUALITY_OK")
	quit(0)

func _capture_value(rules: MangqiStackRules, mv: MangqiStackMove) -> int:
	if mv.kind == MangqiStackMove.Kind.VCAPTURE:
		var below: MangqiPiece = rules.board.piece_below_top(mv.from_x, mv.from_y)
		if below != null:
			return _piece_val(below.type)
		return 0
	var t: MangqiPiece = rules.board.top_at(mv.to_x, mv.to_y)
	if t != null:
		return _piece_val(t.type)
	return 0

func _has_any_capture(moves: Array) -> bool:
	for m in moves:
		var mv := m as MangqiStackMove
		if mv.kind == MangqiStackMove.Kind.CAPTURE or mv.kind == MangqiStackMove.Kind.VCAPTURE:
			return true
	return false

func _count_dark_tops(rules: MangqiStackRules) -> int:
	var n := 0
	for x in 4:
		for y in 4:
			var t: MangqiPiece = rules.board.top_at(x, y)
			if t != null and not t.is_revealed:
				n += 1
	return n

func _fork_rules(src: MangqiStackRules) -> MangqiStackRules:
	# Deep-enough copy for one ply check
	var r := MangqiStackRules.new()
	r.board.clear()
	MangqiPiece.reset_id_counter()
	for x in 4:
		for y in 4:
			for p in src.board.stack_at(x, y):
				var op := p as MangqiPiece
				var np := MangqiPiece.new(op.type, op.color, op.is_revealed)
				np.is_on_board = op.is_on_board
				r.board.push_top(x, y, np)
	r.side_to_move = src.side_to_move
	r.plies_played = src.plies_played
	r.color_assigned = src.color_assigned
	r.outcome = src.outcome
	return r
