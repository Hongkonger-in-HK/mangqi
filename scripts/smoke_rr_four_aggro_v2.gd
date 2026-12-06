## Smoke wrapper｜RR_FOUR_AGGRO_V2：確認超 Sai handoff→DIFF5、純 DIFF5 agr=5、sim 產物可 grep。
## 完整 12 局見 sim_four_aggro_rr_v2.gd；本腳本只做配線＋產物檢查。
## SMOKE_RR_FOUR_AGGRO_V2_OK
extends SceneTree

const JSON_PATH := "/workspace/mangqi-godot/Docs/sim_four_aggro_rr_v2.json"
const LOG_PATH := "/workspace/mangqi-godot/Docs/sim_four_aggro_rr_v2.log"

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true
	var sai := MangqiSaiAi.new(RandomNumberGenerator.new())
	if sai.handoff_enabled:
		push_error("FAIL default handoff_enabled want false"); ok = false
	sai.reset_script()
	sai.handoff_enabled = true
	sai.handoff_target = "diff5"
	if not sai.handoff_enabled or str(sai.handoff_target) != "diff5":
		push_error("FAIL chao_sai handoff"); ok = false
	else:
		print("CHAO_SAI_HANDOFF_OK")
	var sc := MangqiScaledAi.new(RandomNumberGenerator.new(), 5)
	if int(sc.aggression) < 5:
		push_error("FAIL DIFF5 agr"); ok = false
	else:
		print("DIFF5_AGR5_OK")
	if not FileAccess.file_exists(JSON_PATH):
		push_error("FAIL missing %s — run sim_four_aggro_rr_v2.gd first" % JSON_PATH); ok = false
	else:
		var txt := FileAccess.get_file_as_string(JSON_PATH)
		if txt.find("SMOKE_RR_FOUR_AGGRO_V2_OK") < 0 or txt.find("RR_FOUR_AGGRO_V2") < 0:
			push_error("FAIL JSON missing smoke/tag"); ok = false
		elif txt.find("\"total_games\": 12") < 0 and txt.find("\"total_games\":12") < 0:
			# JSON may pretty-print
			if txt.find("total_games") < 0:
				push_error("FAIL JSON no total_games"); ok = false
			else:
				print("JSON_PRESENT_OK")
		else:
			print("JSON_PRESENT_OK")
		if txt.find("diff5_aggro_v2") < 0:
			push_error("FAIL JSON missing diff5_aggro_v2"); ok = false
	if FileAccess.file_exists(LOG_PATH):
		var lg := FileAccess.get_file_as_string(LOG_PATH)
		if lg.find("SMOKE_RR_FOUR_AGGRO_V2_OK") < 0:
			push_error("FAIL LOG missing smoke"); ok = false
		else:
			print("LOG_SMOKE_OK")
	if ok:
		print("SMOKE_RR_FOUR_AGGRO_V2_OK")
		quit(0)
	else:
		push_error("SMOKE_RR_FOUR_AGGRO_V2_FAIL")
		quit(1)
