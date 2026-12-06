## 地圖三大賽進度與結算（學界／全港／國際）。存 user://，重整後仍在。
## 模式名「冚棋」冚 = U+519A（冖＋山），勿寫形近誤字。
class_name MangqiTournamentProgress
extends RefCounted

enum EventId { XUEJIE = 0, QUANGANG = 1, GUOJI = 2 }
enum ModeId { CLASSIC = 0, FOUR = 1, STEREO = 2, KAM = 3 }
enum GameResult { WIN = 0, LOSS = 1, DRAW = 2 }

const SAVE_PATH := "user://mangqi_tournament.cfg"
const EVENT_NAMES: PackedStringArray = ["學界賽", "全港賽", "國際賽"]
## 第四項必須是「冚棋」（U+519A）。
const MODE_NAMES: PackedStringArray = ["經典", "四人", "立體", "冚棋"]
const DIFF_LABELS: PackedStringArray = ["高", "中", "低"]
const RR_MODE_ORDER: Array = [ModeId.CLASSIC, ModeId.FOUR, ModeId.STEREO, ModeId.KAM]
const RR_COUNT := 4

## Persistent eligibility: winning 學界 unlocks 全港; winning 全港 unlocks 國際.
var won_xuejie: bool = false
var won_quangang: bool = false
var won_guoji: bool = false
## t620：全港／國際 settle 即消耗並重鎖（缺省 false）。
var quangang_consumed: bool = false
var guoji_consumed: bool = false

## In-progress run (also persisted so a refresh can resume).
var active: bool = false
var event_id: int = -1
var char_id: int = 0
var results: Array = []
var in_tiebreak: bool = false
## Drawn student ids for the current unfinished game. Reused on reload / continue / resign-cancel.
var opponent_ids: PackedStringArray = PackedStringArray()
var opponent_game_index: int = -1

var settled: bool = false
var tournament_won: bool = false
## "win" | "lose" | "tiebreak_draw" | ""
var settlement_kind: String = ""

static func event_name(eid: int) -> String:
	if eid >= 0 and eid < EVENT_NAMES.size():
		return EVENT_NAMES[eid]
	return ""


static func mode_name(mid: int) -> String:
	if mid >= 0 and mid < MODE_NAMES.size():
		return MODE_NAMES[mid]
	return ""


## School-flow diff: 0 高 / 1 中 / 2 低。學界＝低、全港＝中、國際＝高。
static func difficulty_for_event(eid: int) -> int:
	match eid:
		EventId.XUEJIE:
			return 2
		EventId.QUANGANG:
			return 1
		EventId.GUOJI:
			return 0
		_:
			return 2


static func difficulty_label(diff: int) -> String:
	if diff >= 0 and diff < DIFF_LABELS.size():
		return DIFF_LABELS[diff]
	return ""


static func rr_mode_at(index: int) -> int:
	if index < 0 or index >= RR_MODE_ORDER.size():
		return ModeId.CLASSIC
	return int(RR_MODE_ORDER[index])


func is_unlocked(eid: int) -> bool:
	match eid:
		EventId.XUEJIE:
			return true
		EventId.QUANGANG:
			return won_xuejie and not quangang_consumed
		EventId.GUOJI:
			return won_quangang and not guoji_consumed
		_:
			return false


func lock_reason(eid: int) -> String:
	if is_unlocked(eid):
		return ""
	match eid:
		EventId.QUANGANG:
			if quangang_consumed:
				return "已打過全港賽"
			return "請先贏學界賽"
		EventId.GUOJI:
			if guoji_consumed:
				return "已打過國際賽"
			return "請先贏全港賽"
		_:
			return "尚未解鎖"


func win_count() -> int:
	var n := 0
	var limit := mini(results.size(), RR_COUNT)
	for i in limit:
		if int(results[i]) == GameResult.WIN:
			n += 1
	return n


func rr_complete() -> bool:
	return results.size() >= RR_COUNT and not in_tiebreak


func current_mode() -> int:
	if in_tiebreak:
		return ModeId.CLASSIC
	var i := results.size()
	if i >= RR_COUNT:
		return ModeId.CLASSIC
	return rr_mode_at(i)


func current_mode_name() -> String:
	return mode_name(current_mode())


func allow_rematch() -> bool:
	# 大賽中途不提供「新對局」重打同一局；決勝和棋亦不自動重打。
	return false


func can_start(eid: int) -> bool:
	return is_unlocked(eid)


func start_event(eid: int, picked_char: int) -> bool:
	if not can_start(eid):
		return false
	active = true
	event_id = eid
	char_id = picked_char
	results.clear()
	in_tiebreak = false
	settled = false
	tournament_won = false
	settlement_kind = ""
	opponent_ids = PackedStringArray()
	opponent_game_index = -1
	save()
	return true


## Record one finished game. Resign / mid-game quit must be passed as LOSS.
## Round-robin draws are neither win nor loss and are not replayed.
## After exactly 2 wins in four games, enter a classic tiebreak (same diff).
## Tiebreak win = tournament win; tiebreak loss = tournament loss;
## tiebreak draw = not a tournament win, no auto rematch, no unlock
## （偏差／待 Jacky 定：不把決勝和棋當負，也不自動再打一局經典）。
func record_result(res: int) -> void:
	if not active or settled:
		return
	if in_tiebreak:
		results.append(res)
		_settle_tiebreak(res)
		save()
		return
	if results.size() >= RR_COUNT:
		return
	results.append(res)
	if results.size() >= RR_COUNT:
		_settle_after_rr()
	save()


func record_quit_as_loss() -> void:
	record_result(GameResult.LOSS)


func _settle_after_rr() -> void:
	var w := win_count()
	if w >= 3:
		_mark_settled(true, "win")
	elif w <= 1:
		_mark_settled(false, "lose")
	else:
		# Exactly 2 wins: classic tiebreak, not settled yet.
		in_tiebreak = true
		settled = false
		tournament_won = false
		settlement_kind = ""


func _settle_tiebreak(res: int) -> void:
	in_tiebreak = false
	if res == GameResult.WIN:
		_mark_settled(true, "win")
	elif res == GameResult.LOSS:
		_mark_settled(false, "lose")
	else:
		# Draw: not a tournament win, do not treat as a loss, do not rematch.
		_mark_settled(false, "tiebreak_draw")


func _mark_settled(won: bool, kind: String) -> void:
	settled = true
	in_tiebreak = false
	tournament_won = won
	settlement_kind = kind
	if won:
		match event_id:
			EventId.XUEJIE:
				won_xuejie = true
			EventId.QUANGANG:
				won_quangang = true
			EventId.GUOJI:
				won_guoji = true
	# t620：settle（勝／負／決勝和）當下才消耗；active run 不預先 consume。
	match event_id:
		EventId.QUANGANG:
			quangang_consumed = true
		EventId.GUOJI:
			guoji_consumed = true


func result_title() -> String:
	return "%s結果" % event_name(event_id)


func result_body() -> String:
	var lines: PackedStringArray = []
	var w := win_count()
	lines.append("四局勝場：%d" % w)
	var shown := mini(results.size(), RR_COUNT)
	for i in shown:
		var r := int(results[i])
		var word := "和"
		if r == GameResult.WIN:
			word = "勝"
		elif r == GameResult.LOSS:
			word = "負"
		lines.append("%s：%s" % [mode_name(rr_mode_at(i)), word])
	if results.size() > RR_COUNT:
		var tr := int(results[RR_COUNT])
		var tw := "和"
		if tr == GameResult.WIN:
			tw = "勝"
		elif tr == GameResult.LOSS:
			tw = "負"
		lines.append("決勝經典：%s" % tw)
	lines.append("勝三即贏；勝二進決勝經典")
	if settlement_kind == "win":
		lines.append("已贏得%s。" % event_name(event_id))
		if event_id == EventId.XUEJIE:
			lines.append("全港賽已解鎖。")
		elif event_id == EventId.QUANGANG:
			lines.append("國際賽已解鎖。")
	elif settlement_kind == "tiebreak_draw":
		lines.append("決勝和棋，未贏得大賽。")
		if event_id == EventId.XUEJIE:
			lines.append("可再打同一大賽。")
	else:
		if event_id == EventId.XUEJIE:
			lines.append("未贏得%s。可再打同一大賽。" % event_name(event_id))
		else:
			lines.append("未贏得%s。" % event_name(event_id))
	return "\n".join(lines)


func clear_active() -> void:
	active = false
	event_id = -1
	char_id = 0
	results.clear()
	in_tiebreak = false
	settled = false
	tournament_won = false
	settlement_kind = ""
	opponent_ids = PackedStringArray()
	opponent_game_index = -1
	save()


func save() -> void:
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(SAVE_PATH):
		cfg.load(SAVE_PATH)
	cfg.set_value("eligibility", "won_xuejie", won_xuejie)
	cfg.set_value("eligibility", "won_quangang", won_quangang)
	cfg.set_value("eligibility", "won_guoji", won_guoji)
	cfg.set_value("eligibility", "quangang_consumed", quangang_consumed)
	cfg.set_value("eligibility", "guoji_consumed", guoji_consumed)
	cfg.set_value("active", "active", active)
	cfg.set_value("active", "event_id", event_id)
	cfg.set_value("active", "char_id", char_id)
	cfg.set_value("active", "in_tiebreak", in_tiebreak)
	cfg.set_value("active", "settled", settled)
	cfg.set_value("active", "tournament_won", tournament_won)
	cfg.set_value("active", "settlement_kind", settlement_kind)
	cfg.set_value("active", "opponent_ids", ",".join(opponent_ids))
	cfg.set_value("active", "opponent_game_index", opponent_game_index)
	var packed := PackedInt32Array()
	for r in results:
		packed.append(int(r))
	cfg.set_value("active", "results", packed)
	cfg.save(SAVE_PATH)


func load_from_disk() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	won_xuejie = bool(cfg.get_value("eligibility", "won_xuejie", false))
	won_quangang = bool(cfg.get_value("eligibility", "won_quangang", false))
	won_guoji = bool(cfg.get_value("eligibility", "won_guoji", false))
	# 遷移：舊檔已有 won_quangang／won_guoji 視已消耗；缺鍵才推導。
	if cfg.has_section_key("eligibility", "quangang_consumed"):
		quangang_consumed = bool(cfg.get_value("eligibility", "quangang_consumed", false))
	else:
		quangang_consumed = won_quangang
	if cfg.has_section_key("eligibility", "guoji_consumed"):
		guoji_consumed = bool(cfg.get_value("eligibility", "guoji_consumed", false))
	else:
		guoji_consumed = won_guoji
	active = bool(cfg.get_value("active", "active", false))
	event_id = int(cfg.get_value("active", "event_id", -1))
	char_id = int(cfg.get_value("active", "char_id", 0))
	in_tiebreak = bool(cfg.get_value("active", "in_tiebreak", false))
	settled = bool(cfg.get_value("active", "settled", false))
	tournament_won = bool(cfg.get_value("active", "tournament_won", false))
	settlement_kind = str(cfg.get_value("active", "settlement_kind", ""))
	opponent_ids = PackedStringArray()
	var raw_ids := str(cfg.get_value("active", "opponent_ids", "")).strip_edges()
	if raw_ids != "":
		for part in raw_ids.split(","):
			var sid := str(part).strip_edges()
			if sid != "":
				opponent_ids.append(sid)
	opponent_game_index = int(cfg.get_value("active", "opponent_game_index", -1))
	results.clear()
	var raw = cfg.get_value("active", "results", PackedInt32Array())
	if typeof(raw) == TYPE_PACKED_INT32_ARRAY:
		for v in raw:
			results.append(int(v))
	elif typeof(raw) == TYPE_ARRAY:
		for v2 in raw:
			results.append(int(v2))


func reset_all() -> void:
	won_xuejie = false
	won_quangang = false
	won_guoji = false
	quangang_consumed = false
	guoji_consumed = false
	clear_active()


## Keep the same person for this unfinished game (reload, continue, resign-cancel).
## Next game, a new event, and 決勝經典 (results.size() changes or ids cleared) redraw.
func ensure_opponents(count: int) -> PackedStringArray:
	if not active or count <= 0:
		return PackedStringArray()
	var ok := opponent_ids.size() == count and opponent_game_index == results.size()
	if ok:
		for oid in opponent_ids:
			if not MangqiTournamentOpponents.belongs_to_event(oid, event_id):
				ok = false
				break
	if ok:
		print("TOURNAMENT_OPP_REUSE event=%s game=%d ids=%s" % [event_name(event_id), opponent_game_index, ",".join(opponent_ids)])
		return opponent_ids
	opponent_ids = MangqiTournamentOpponents.draw_ids(event_id, count)
	opponent_game_index = results.size()
	save()
	print("TOURNAMENT_OPP_DRAW event=%s game=%d ids=%s" % [event_name(event_id), opponent_game_index, ",".join(opponent_ids)])
	return opponent_ids
