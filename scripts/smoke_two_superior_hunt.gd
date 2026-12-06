## Smoke: 雙優勢圍獵已關閉（與 LeadPress 一併取消）. SMOKE_TWO_SUPERIOR_HUNT_OFF_OK
## Docs/AI_PATCH_CANCEL_LEAD_PRESS_HUNT_20261101.md
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true
	if FileAccess.file_exists("res://scripts/ai/lead_press.gd"):
		push_error("FAIL lead_press.gd still present (hunt lived there)")
		ok = false
	else:
		print("HUNT_MODULE_GONE_OK")

	var mid_txt := FileAccess.get_file_as_string("res://scripts/ai/mid_ai.gd")
	var sc_txt := FileAccess.get_file_as_string("res://scripts/ai/scaled_ai.gd")
	for pair in [["mid", mid_txt], ["scaled", sc_txt]]:
		var name: String = pair[0]
		var txt: String = pair[1]
		if "MangqiLeadPress" in txt or "pick_hunt" in txt or "is_hunt_active" in txt:
			push_error("FAIL %s still has hunt hooks" % name)
			ok = false
		else:
			print("NO_HUNT_HOOK_OK ", name)

	if ClassDB.class_exists("MangqiLeadPress"):
		push_error("FAIL MangqiLeadPress still registered")
		ok = false

	if ok:
		print("SMOKE_TWO_SUPERIOR_HUNT_OFF_OK")
		quit(0)
	else:
		print("SMOKE_TWO_SUPERIOR_HUNT_OFF_FAIL")
		quit(1)
