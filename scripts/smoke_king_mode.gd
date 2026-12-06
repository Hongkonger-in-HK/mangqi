## Smoke: 棋王模式／隱藏挑戰已移除；經典高難度改用 MangqiSaiAi。
extends SceneTree

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var ok := true

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(home)
	for _i in 6:
		await process_frame

	if home._mode_select_panel == null:
		push_error("FAIL: mode select panel missing")
		ok = false
	elif _has_king_label(home._mode_select_panel):
		push_error("FAIL: mode select still shows 棋王")
		ok = false
	else:
		print("NO_KING_MODE_UI_OK")

	var session := MangqiMatchSession.new()
	session.start_match(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVAI)
	if session._ai == null or not (session._ai is MangqiSaiAi):
		push_error("FAIL: HARD should use MangqiSaiAi")
		ok = false
	elif session.is_sai_challenge:
		push_error("FAIL: HARD must not set is_sai_challenge")
		ok = false
	elif MangqiMatchSession.difficulty_label(MangqiMatchSession.AiLevel.HARD) != "Sai":
		push_error("FAIL: HARD label must be Sai")
		ok = false
	else:
		print("HARD_USES_SAI_OK")

	if ok:
		print("SMOKE_KING_MODE_OK")
		quit(0)
	else:
		print("SMOKE_KING_MODE_FAIL")
		quit(1)


func _has_king_label(node: Node) -> bool:
	if node is Label:
		if "棋王" in (node as Label).text:
			return true
	if node is Button:
		if "棋王" in (node as Button).text:
			return true
	for c in node.get_children():
		if _has_king_label(c):
			return true
	return false
