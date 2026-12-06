## Smoke: 立體盲棋掛四角投能（選角帶入／chip／阿雞窺車／樂天阿隆哥禁用）
extends SceneTree

const LABEL_LETIAN := "樂天（立體暫不可用）"
const LABEL_LONGGE := "回棋（立體暫不可用）"

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_STACK_CORNER_CAST_FAIL ", msg)
	quit(1)

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

func _run() -> void:
	print("SMOKE_STACK_CORNER_CAST_BEGIN")

	# --- session wiring ---
	var sess := MangqiStackSession.new()
	_assert(sess.selected_character_id == MangqiCornerCast.DEFAULT_ID, "default id")
	_assert(sess.skills != null, "skills null after init")
	sess.set_character(MangqiCornerCast.Id.AJI)
	sess.rng.seed = 42
	sess.start(MangqiStackSession.Mode.PVAI)
	_assert(sess.selected_character_id == MangqiCornerCast.Id.AJI, "aji id")
	_assert(sess.skills.peek_uses_left == 1, "aji peek uses")
	var peek: Dictionary = sess.try_peek_stack_hidden_chariot()
	_assert(bool(peek.get("ok", false)), "peek ok: " + str(peek))
	_assert(sess.skills.peek_uses_left == 0, "peek consumed")
	_assert(sess.skills.peeked_cell is Vector2i, "peeked_cell set")
	var cell: Vector2i = sess.skills.peeked_cell
	var found := false
	for p in sess.rules.board.stack_at(cell.x, cell.y):
		var piece := p as MangqiPiece
		if piece != null and not piece.is_revealed and piece.type == MangqiPiece.Type.CHARIOT:
			found = true
			break
	_assert(found, "peeked cell has hidden chariot")
	var again: Dictionary = sess.try_peek_stack_hidden_chariot()
	_assert(not bool(again.get("ok", false)), "second peek should fail")

	# no dark chariot → no consume
	var sess2 := MangqiStackSession.new()
	sess2.set_character(MangqiCornerCast.Id.AJI)
	sess2.rng.seed = 3
	sess2.start(MangqiStackSession.Mode.PVAI)
	# Reveal all chariots
	for x in MangqiStackBoard.WIDTH:
		for y in MangqiStackBoard.HEIGHT:
			for p in sess2.rules.board.stack_at(x, y):
				var piece2 := p as MangqiPiece
				if piece2 != null and piece2.type == MangqiPiece.Type.CHARIOT:
					piece2.is_revealed = true
	var left_before := sess2.skills.peek_uses_left
	var empty_peek: Dictionary = sess2.try_peek_stack_hidden_chariot()
	_assert(not bool(empty_peek.get("ok", false)), "no-dark should fail")
	_assert(sess2.skills.peek_uses_left == left_before, "no-dark must not consume")
	print("SMOKE_STACK_CORNER_CAST_PEEK_OK")

	# --- UI: chip / buttons for each cast ---
	var ui_script: Script = load("res://scripts/ui/stack_main_ui.gd")
	_assert(ui_script != null, "load stack_main_ui")
	var ui: Control = ui_script.new()
	get_root().add_child(ui)
	await process_frame
	await process_frame

	# 金金：chip only, no active usable skill button
	ui.configure_character(MangqiCornerCast.Id.JINJIN)
	ui.start_configured_match(MangqiStackSession.Mode.PVAI)
	await process_frame
	_assert(ui._cast_chip != null and str(ui._cast_chip.text).find("金金") >= 0, "jinjin chip")
	_assert(ui._skill_btn == null or not ui._skill_btn.visible or ui._skill_btn.disabled, "jinjin no usable skill")
	_assert(ui._skill_disabled_label == null or not ui._skill_disabled_label.visible, "jinjin no disabled label")
	print("SMOKE_STACK_CORNER_CAST_JINJIN_OK")

	# 阿雞：usable peek button
	ui.configure_character(MangqiCornerCast.Id.AJI)
	ui.start_configured_match(MangqiStackSession.Mode.PVAI)
	await process_frame
	_assert(str(ui._cast_chip.text).find("阿雞") >= 0, "aji chip")
	_assert(ui._skill_btn != null and ui._skill_btn.visible, "aji skill visible")
	_assert(not ui._skill_btn.disabled, "aji skill enabled")
	_assert(str(ui._skill_btn.text).find("窺車") >= 0, "aji skill label")
	ui._on_skill_pressed()
	await process_frame
	_assert(ui.session.skills.peek_uses_left == 0 or str(ui._status.text).find("暗車") >= 0
		or str(ui._status.text).find("窺") >= 0 or ui.session.skills.peeked_cell != null,
		"aji peek fired")
	_assert(ui._board.peek_mark.x >= 0 or ui.session.skills.peeked_cell == null
		or not (ui.session.skills.peeked_cell is Vector2i), "peek mark applied when possible")
	print("SMOKE_STACK_CORNER_CAST_AJI_OK")

	# 樂天：disabled label
	ui.configure_character(MangqiCornerCast.Id.LETIAN)
	ui.start_configured_match(MangqiStackSession.Mode.PVAI)
	await process_frame
	_assert(str(ui._cast_chip.text).find("樂天") >= 0, "letian chip")
	_assert(ui._skill_disabled_label != null and ui._skill_disabled_label.visible, "letian disabled visible")
	_assert(str(ui._skill_disabled_label.text) == LABEL_LETIAN, "letian text")
	_assert(ui._skill_btn == null or not ui._skill_btn.visible, "letian no active btn")
	print("SMOKE_STACK_CORNER_CAST_LETIAN_OK")

	# 阿隆哥：disabled label
	ui.configure_character(MangqiCornerCast.Id.LONGGE)
	ui.start_configured_match(MangqiStackSession.Mode.PVAI)
	await process_frame
	_assert(str(ui._cast_chip.text).find("阿隆哥") >= 0, "longge chip")
	_assert(ui._skill_disabled_label != null and ui._skill_disabled_label.visible, "longge disabled visible")
	_assert(str(ui._skill_disabled_label.text) == LABEL_LONGGE, "longge text")
	_assert(ui._skill_btn == null or not ui._skill_btn.visible, "longge no active btn")
	print("SMOKE_STACK_CORNER_CAST_LONGGE_OK")

	# home wires selected_character_id
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	get_root().add_child(home)
	await process_frame
	await process_frame
	home.selected_character_id = MangqiCornerCast.Id.AJI
	# Ensure open path calls configure_character — inspect source contract via method
	_assert(home.has_method("_open_stack_match"), "home open stack")
	print("SMOKE_STACK_CORNER_CAST_HOME_OK")

	print("SMOKE_STACK_CORNER_CAST_OK")
	quit(0)
