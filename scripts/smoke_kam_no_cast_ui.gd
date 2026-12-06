## Smoke: 冚棋禁用投能 UI（設定 hint／開局面板／對局 HUD）＋無 CornerCastRuntime。
extends SceneTree

const NO_CAST := "本模式不可用技能。"

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	print("SMOKE_KAM_NO_CAST_UI_FAIL ", msg)
	quit(1)

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

func _run() -> void:
	print("SMOKE_KAM_NO_CAST_UI_BEGIN")

	# --- session: no CornerCastRuntime property / instance ---
	var session := MangqiKamSession.new()
	session.rng.seed = 11
	session.start(MangqiKamSession.Mode.PVAI, MangqiKamSession.AiLevel.EASY)
	var sess_prop_names: PackedStringArray = []
	for prop in session.get_property_list():
		var n := str(prop.get("name", ""))
		sess_prop_names.append(n)
		_assert(n.findn("CornerCast") < 0, "session prop has CornerCast: " + n)
		_assert(n.findn("corner_cast") < 0, "session prop has corner_cast: " + n)
		_assert(n != "skills" and n != "skills_b", "session must not expose skills")
	print("SMOKE_KAM_NO_CAST_UI_SESSION_OK")

	# --- home setup overlay ---
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	_assert(home_script != null, "load home_ui")
	var home: Control = home_script.new()
	get_root().add_child(home)
	await process_frame
	await process_frame

	_assert(home._kam_setup_hint != null, "kam setup hint missing")
	_assert(str(home._kam_setup_hint.text).find(NO_CAST) >= 0, "setup hint missing NO_CAST sentence")
	_assert(home._kam_setup_no_cast_label != null, "setup no-cast label missing")
	_assert(str(home._kam_setup_no_cast_label.text) == NO_CAST, "setup no-cast label text")
	# Open setup so visible=true for panel children
	if home.has_method("_on_choose_kam_mode"):
		home._on_choose_kam_mode()
	elif home._kam_setup_panel != null:
		home._kam_setup_panel.visible = true
	await process_frame
	_assert(home._kam_setup_panel != null and home._kam_setup_panel.visible, "kam setup panel not visible")
	_assert(home._kam_setup_hint.visible, "setup hint not visible")
	_assert(home._kam_setup_no_cast_label.visible, "setup no-cast label not visible")
	print("SMOKE_KAM_NO_CAST_UI_SETUP_OK")

	# --- match HUD ---
	var kui_script: Script = load("res://scripts/ui/kam_main_ui.gd")
	_assert(kui_script != null, "load kam_main_ui")
	var kui: Control = kui_script.new()
	get_root().add_child(kui)
	await process_frame
	await process_frame
	_assert(kui._no_cast_label != null, "_no_cast_label missing")
	_assert(str(kui._no_cast_label.text).find(NO_CAST) >= 0, "hud no-cast text")
	_assert(kui._no_cast_label.visible, "hud no-cast not visible")
	# No CornerCastRuntime on main_ui or its session
	_assert(kui.session != null, "kui.session null")
	for prop in kui.get_property_list():
		var pn := str(prop.get("name", ""))
		_assert(pn.findn("CornerCast") < 0, "main_ui prop CornerCast: " + pn)
	# Any skill/cast buttons must be hidden or disabled (none expected)
	var bad_btns: PackedStringArray = []
	_collect_skillish_buttons(kui, bad_btns)
	_assert(bad_btns.is_empty(), "usable skill/cast buttons: " + ",".join(bad_btns))
	print("SMOKE_KAM_NO_CAST_UI_HUD_OK")

	print("SMOKE_KAM_NO_CAST_UI_OK")
	quit(0)

func _collect_skillish_buttons(node: Node, out: PackedStringArray) -> void:
	if node is Button:
		var b: Button = node
		var t := str(b.text)
		var nm := str(b.name)
		var looks := (t.find("投能") >= 0 or t.find("技能") >= 0 or t.find("窺車") >= 0
			or t.find("回棋") >= 0 or nm.findn("skill") >= 0 or nm.findn("cast") >= 0)
		if looks and b.visible and not b.disabled:
			out.append("%s:%s" % [nm, t])
	for c in node.get_children():
		_collect_skillish_buttons(c, out)
