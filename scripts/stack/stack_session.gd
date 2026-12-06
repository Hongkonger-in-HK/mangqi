## Stack mode session: PvAI or same-machine hotseat. Hotseat Elo when both seats logged in.
class_name MangqiStackSession
extends RefCounted

enum Mode { PVAI, HOTSEAT }
## 學校 高／中／低。雙人熱座不使用難度。
enum AiLevel { HIGH, MID, LOW }

var rules: MangqiStackRules
var mode: Mode = Mode.PVAI
var ai: MangqiStackAi
var ai_level: int = AiLevel.HIGH
var human_color: MangqiPiece.ColorSide = MangqiPiece.ColorSide.RED
var has_started: bool = false
var rng := RandomNumberGenerator.new()

## Elo (hotseat only when both usernames set). PvAI writes human slot only.
var player_a_username: String = ""
var player_b_username: String = ""
var red_rating: int = MangqiEloCalculator.STARTING_RATING
var black_rating: int = MangqiEloCalculator.STARTING_RATING
var red_display_name: String = "紅方"
var black_display_name: String = "黑方"
var _elo_settled: bool = false
var new_rating_red = null
var new_rating_black = null
var rating_delta_red = null
var rating_delta_black = null
## PvAI human rating slot mirrors classic (new_rating_red).
var elo_enabled: bool = false

## 四角投能（桌面立體）。樂天／阿隆哥本輪單技禁用（見 stack_main_ui）。
var selected_character_id: int = MangqiCornerCast.DEFAULT_ID
var skills: MangqiCornerCastRuntime = null

func _init() -> void:
	rules = MangqiStackRules.new()
	ai = MangqiStackAi.new()
	rng.randomize()
	skills = MangqiCornerCastRuntime.new()
	skills.reset_for_match(selected_character_id)

func set_character(id: int) -> void:
	selected_character_id = id if MangqiCornerCast.is_valid_id(id) else MangqiCornerCast.DEFAULT_ID
	if skills == null:
		skills = MangqiCornerCastRuntime.new()
	skills.reset_for_match(selected_character_id)

func start(p_mode: Mode = Mode.PVAI, level: int = -1) -> void:
	mode = p_mode
	# 雙人跳過難度，沿用現況（高）。PvAI 無明示則同樣為高。
	if p_mode == Mode.HOTSEAT or level < 0:
		ai_level = AiLevel.HIGH
	else:
		ai_level = clampi(level, AiLevel.HIGH, AiLevel.LOW)
	if ai == null:
		ai = MangqiStackAi.new()
	ai.difficulty = ai_level
	ai.reset_history()
	rules.start_new(rng)
	human_color = MangqiPiece.ColorSide.RED
	has_started = true
	_elo_settled = false
	new_rating_red = null
	new_rating_black = null
	rating_delta_red = null
	rating_delta_black = null
	if skills == null:
		skills = MangqiCornerCastRuntime.new()
	skills.reset_for_match(selected_character_id)

## 阿雞窺車（立體）：掃描各層未揭車，標格僅己見；無暗車不耗次數。
## 樂天／阿隆哥本輪不實作（UI 單技禁用）。
func try_peek_stack_hidden_chariot() -> Dictionary:
	if skills == null:
		return {"ok": false, "reason": "無投能"}
	if skills.character_id != MangqiCornerCast.Id.AJI:
		skills.last_stub_message = "僅阿雞可窺車"
		return {"ok": false, "reason": skills.last_stub_message}
	if skills.peek_uses_left <= 0:
		skills.last_stub_message = "本局窺車已用完"
		return {"ok": false, "reason": skills.last_stub_message}
	var cells: Array = _hidden_chariot_cells_on_stack()
	if cells.is_empty():
		skills.last_stub_message = "盤上已無暗車"
		return {"ok": false, "reason": skills.last_stub_message}
	var pick: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
	skills.peek_uses_left -= 1
	skills.peeked_cell = pick
	skills.last_stub_message = "暗車已標（僅你可見）"
	return {
		"ok": true,
		"stub": false,
		"cell": pick,
		"message": skills.last_stub_message,
	}

func _hidden_chariot_cells_on_stack() -> Array:
	var cells: Array = []
	if rules == null or rules.board == null:
		return cells
	var board: MangqiStackBoard = rules.board
	for x in MangqiStackBoard.WIDTH:
		for y in MangqiStackBoard.HEIGHT:
			for p in board.stack_at(x, y):
				var piece := p as MangqiPiece
				if piece == null or not piece.is_on_board or piece.is_revealed:
					continue
				if piece.type != MangqiPiece.Type.CHARIOT:
					continue
				var cell := Vector2i(x, y)
				if cell not in cells:
					cells.append(cell)
				break
	return cells

func configure_ratings(p_red: int, p_black: int = MangqiEloCalculator.STARTING_RATING) -> void:
	red_rating = p_red
	black_rating = p_black

func is_finished() -> bool:
	return rules != null and rules.is_finished()

func is_human_turn() -> bool:
	if rules == null or rules.is_finished():
		return false
	if mode == Mode.HOTSEAT:
		return true
	if not rules.color_assigned:
		return true
	return rules.side_to_move == human_color

func try_player_move(move: MangqiStackMove) -> bool:
	if not is_human_turn():
		return false
	var ok := rules.try_apply(move)
	if ok and mode == Mode.PVAI and rules.color_assigned and rules.plies_played == 1:
		human_color = _color_of_last_flip_side()
	if ok and is_finished():
		_settle_elo_if_needed()
	return ok

func _color_of_last_flip_side() -> MangqiPiece.ColorSide:
	if rules.side_to_move == MangqiPiece.ColorSide.RED:
		return MangqiPiece.ColorSide.BLACK
	return MangqiPiece.ColorSide.RED

func do_ai_move() -> bool:
	if mode != Mode.PVAI or rules.is_finished():
		return false
	if is_human_turn():
		return false
	var mv: MangqiStackMove = ai.choose_move(rules)
	if mv == null:
		return false
	var ok := rules.try_apply(mv)
	if ok and is_finished():
		_settle_elo_if_needed()
	return ok

func resign_human() -> void:
	if rules == null or rules.is_finished():
		return
	if mode == Mode.HOTSEAT:
		rules.resign(rules.side_to_move)
	else:
		var side := human_color
		if not rules.color_assigned:
			side = rules.side_to_move
		rules.resign(side)
	_settle_elo_if_needed()

func elo_settled() -> bool:
	return _elo_settled

func _settle_elo_if_needed() -> void:
	# 2026-11-14: 勝負不再計分；不計算、不寫回 Elo。
	return
