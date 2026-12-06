## UX 1–6 共用字句、楷書與局內卡樣式。冚 = U+519A；立體的體 = U+9AD4。
## 楷書缺「→」與「〔〕」，畫面不用這兩個符號。
class_name MangqiUx16Ui
extends RefCounted

const KAI_FONT_PATH := "res://assets/fonts/mangqi-ui-kai-subset.ttf"
const RULES_SENTENCE := "依序打經典、四人、立體、冚棋。勝三局即贏得此賽；勝兩局再打一局同難度經典決勝；和棋不計勝負。"
const RESULT_RULE_LINE := "勝三即贏；勝二進決勝經典"
const PICK_CHAR_PROMPT := "請先選角色"
const RETURN_CONFIRM := "退出本局將記為負，並進入下一局。\n確定？"
const RESIGN_CONFIRM := "確定認輸？"
const TIEBREAK_TITLE := "決勝經典"
const TIEBREAK_BODY := "本局為決勝，使用此賽難度的經典。勝則贏得此賽，負則未贏得此賽。"
const TIEBREAK_BUTTON := "開始決勝經典"
const STILL_FINISH_REMAINING := "已勝三局，仍須打完剩下的局才結算。"
const LOADING_TITLE := "載入對局"
const LOADING_STACK_PREP := "正在準備立體棋盤"
const COMPUTER_LABEL := "電腦"
const YOU_PREFIX := "你｜"

static var _kai: FontFile = null

static func kai_font() -> FontFile:
	if _kai != null:
		return _kai
	if ResourceLoader.exists(KAI_FONT_PATH):
		_kai = load(KAI_FONT_PATH) as FontFile
	return _kai


static func apply_kai(ctrl: Control, size: int = 0) -> void:
	if ctrl == null:
		return
	var f: FontFile = kai_font()
	if f != null:
		ctrl.add_theme_font_override("font", f)
	if size > 0:
		ctrl.add_theme_font_size_override("font_size", size)


## 大賽小條：四種模式共用。加深色描邊＋不透明襪底，黃天上不必靠近也讀得清。
static func apply_tour_hud_label(lbl: Label) -> void:
	if lbl == null:
		return
	apply_kai(lbl, 16)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.75))
	lbl.add_theme_color_override("font_outline_color", Color(0.10, 0.07, 0.04, 1.0))
	lbl.add_theme_constant_override("outline_size", 8)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.09, 0.05, 0.92)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	lbl.add_theme_stylebox_override("normal", sb)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Returns every character in text that the font cmap does not contain.
## Spaces and ASCII digits are still checked if the font lacks them.
static func missing_glyphs(font: Font, text: String) -> PackedStringArray:
	var missing := PackedStringArray()
	if font == null:
		missing.append("(no-font)")
		return missing
	var seen: Dictionary = {}
	for i in text.length():
		var ch := text[i]
		if ch == "\n" or ch == "\t":
			continue
		var code := text.unicode_at(i)
		if seen.has(code):
			continue
		seen[code] = true
		if not _font_has_char(font, code):
			missing.append(ch)
	return missing


static func _font_has_char(font: Font, code: int) -> bool:
	if font.has_method("has_char"):
		return bool(font.call("has_char", code))
	# FontFile / TextServer fallback.
	var idx: int = font.get_glyph_index(16, code, 0)
	return idx != 0


static func assert_kai_covers(text: String) -> PackedStringArray:
	return missing_glyphs(kai_font(), text)


static func result_word(res: int) -> String:
	if res == MangqiTournamentProgress.GameResult.WIN:
		return "勝"
	if res == MangqiTournamentProgress.GameResult.LOSS:
		return "負"
	return "和"


static func char_banner_text(tour: MangqiTournamentProgress, event_id: int, continuing: bool) -> String:
	var eid: int = event_id
	if eid < 0 and tour != null:
		eid = tour.event_id
	var ev := MangqiTournamentProgress.event_name(eid)
	if continuing:
		if tour != null and tour.in_tiebreak:
			return "繼續：%s｜決勝經典" % ev
		var n := 1
		var mode := MangqiTournamentProgress.mode_name(MangqiTournamentProgress.rr_mode_at(0))
		if tour != null and tour.active:
			n = tour.results.size() + 1
			mode = tour.current_mode_name()
		return "繼續：%s｜第 %d／4 局 %s" % [ev, n, mode]
	var diff := MangqiTournamentProgress.difficulty_label(MangqiTournamentProgress.difficulty_for_event(eid))
	if tour != null and tour.active and tour.event_id == eid and tour.in_tiebreak:
		return "%s｜難度%s｜決勝經典" % [ev, diff]
	var n2 := 1
	var mode2 := MangqiTournamentProgress.mode_name(MangqiTournamentProgress.rr_mode_at(0))
	if tour != null and tour.active and tour.event_id == eid and not tour.settled:
		n2 = tour.results.size() + 1
		mode2 = tour.current_mode_name()
	return "%s｜難度%s｜第 %d／4 局 %s" % [ev, diff, n2, mode2]


static func hud_bar_text(tour: MangqiTournamentProgress) -> String:
	if tour == null or not tour.active:
		return ""
	var ev := MangqiTournamentProgress.event_name(tour.event_id)
	var w := tour.win_count()
	if tour.in_tiebreak:
		return "%s  %d勝  決勝  經典" % [ev, w]
	var n := mini(tour.results.size() + 1, MangqiTournamentProgress.RR_COUNT)
	return "%s  %d勝  %d／4  %s" % [ev, w, n, tour.current_mode_name()]


static func midcard_body(tour: MangqiTournamentProgress) -> String:
	if tour == null or tour.results.is_empty():
		return ""
	var last_i := tour.results.size() - 1
	var word := result_word(int(tour.results[last_i]))
	var mode := "決勝經典"
	if last_i < MangqiTournamentProgress.RR_COUNT:
		mode = MangqiTournamentProgress.mode_name(MangqiTournamentProgress.rr_mode_at(last_i))
	var text := "%s：%s。目前 %d 勝。" % [mode, word, tour.win_count()]
	if tour.settled or tour.in_tiebreak:
		return text
	if tour.results.size() < MangqiTournamentProgress.RR_COUNT:
		text += "下一局：%s" % tour.current_mode_name()
		if tour.win_count() >= 3:
			text += "。" + STILL_FINISH_REMAINING
	return text


static func midcard_button(tour: MangqiTournamentProgress) -> String:
	if tour == null or tour.settled:
		return "關閉"
	if tour.in_tiebreak:
		return TIEBREAK_BUTTON
	return "開始%s" % tour.current_mode_name()


static func four_open_sentence(name_a: String, name_b: String, opp_c: String = "", opp_d: String = "") -> String:
	# Brief used 〔〕, but kai lacks U+3014/U+3015. Use 「」 which the font has.
	if opp_c != "" and opp_d != "":
		return "本局你同時下「%s」和「%s」，對「%s」和「%s」。" % [name_a, name_b, opp_c, opp_d]
	return "本局你同時下「%s」和「%s」，對兩席電腦。" % [name_a, name_b]


static func you_label(char_name: String) -> String:
	# 四人人類席只回角色名，不再加「你｜」。經典／立體／冚玩家席本來就只用角色名。
	return char_name


static func opaque_dim_color() -> Color:
	return Color(0.07, 0.06, 0.05, 1)


static func cream_card_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#F8E6C8")
	sb.border_color = Color("#E0C08A")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(20)
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 8
	return sb


static func apply_match_action_button(btn: Button) -> void:
	if btn == null:
		return
	# Do not use BTN_ART_ACTION: that texture has baked 「行動」 under the label.
	apply_kai(btn, 20)
	MangqiClassicHudChrome.apply_color_button(
		btn, MangqiClassicHudChrome.BTN_ACTION, MangqiClassicHudChrome.TEXT_FILL_WHITE,
		22, 20, MangqiClassicHudChrome.BTN_BROWN_LINE, 3, MangqiClassicHudChrome.TEXT_OUTLINE, 4
	)
	if btn.custom_minimum_size.x < 100:
		btn.custom_minimum_size = Vector2(120, 44)
	if btn.custom_minimum_size.y < 44:
		btn.custom_minimum_size.y = 44


static func all_new_strings_for_font_check() -> PackedStringArray:
	var out := PackedStringArray()
	out.append(RULES_SENTENCE)
	out.append(RESULT_RULE_LINE)
	out.append(PICK_CHAR_PROMPT)
	out.append(RETURN_CONFIRM)
	out.append(RESIGN_CONFIRM)
	out.append(TIEBREAK_TITLE)
	out.append(TIEBREAK_BODY)
	out.append(TIEBREAK_BUTTON)
	out.append(STILL_FINISH_REMAINING)
	out.append(LOADING_TITLE)
	out.append(LOADING_STACK_PREP)
	out.append(COMPUTER_LABEL)
	out.append("鎖")
	out.append("請先贏學界賽")
	out.append("請先贏全港賽")
	out.append("請先完成進行中的學界賽")
	out.append("請先完成進行中的全港賽")
	out.append("請先完成進行中的國際賽")
	out.append("學界賽｜難度低｜第 1／4 局 經典")
	out.append("繼續：學界賽｜第 2／4 局 四人")
	out.append("繼續：學界賽｜決勝經典")
	out.append("學界賽  0勝  1／4  經典")
	out.append("學界賽  2勝  決勝  經典")
	out.append("經典：負。目前 0 勝。下一局：四人")
	out.append("開始四人")
	out.append("開始經典")
	out.append("開始立體")
	out.append("開始冚棋")
	out.append(you_label("金金"))
	out.append(you_label("阿雞"))
	out.append(you_label("樂天"))
	out.append(you_label("阿隆哥"))
	out.append(four_open_sentence("金金", "阿雞"))
	out.append(four_open_sentence("金金", "樂天", "Sophie", "小川颯"))
	out.append("確定")
	out.append("取消")
	out.append("關閉")
	out.append("載入對局")
	out.append("勝三即贏；勝二進決勝經典")
	out.append("決勝和棋，未贏得大賽。")
	return out
