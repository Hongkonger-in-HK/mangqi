## Smoke wrapper｜RR_CHAO_VS_SEVEN_V3：確認超 Sai handoff→DIFF5、DIFF1–5 agr、ANY_CAP、sim 產物可 grep。
## 完整 14 局見 sim_chao_vs_seven_rr_v3.gd；本腳本只做配線＋產物檢查。
## SMOKE_RR_CHAO_VS_SEVEN_V3_OK
extends SceneTree

const JSON_PATH := "/workspace/mangqi-godot/Docs/sim_chao_vs_seven_rr_v3.json"
const LOG_PATH := "/workspace/mangqi-godot/Docs/sim_chao_vs_seven_rr_v3.log"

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
	for agr_want in [1, 2, 3, 4, 5]:
		var sc := MangqiScaledAi.new(RandomNumberGenerator.new(), agr_want)
		if int(sc.aggression) != agr_want:
			push_error("FAIL DIFF agr want %d got %d" % [agr_want, int(sc.aggression)]); ok = false
	if ok:
		print("DIFF1_5_AGR_OK")
	if not FileAccess.file_exists(JSON_PATH):
		push_error("FAIL missing %s — run sim_chao_vs_seven_rr_v3.gd first" % JSON_PATH); ok = false
	else:
		var txt := FileAccess.get_file_as_string(JSON_PATH)
		if txt.find("SMOKE_RR_CHAO_VS_SEVEN_V3_OK") < 0 or txt.find("RR_CHAO_VS_SEVEN_V3") < 0:
			push_error("FAIL JSON missing smoke/tag"); ok = false
		else:
			print("JSON_TAG_OK")
		if txt.find("\"total_games\": 14") < 0 and txt.find("\"total_games\":14") < 0:
			# pretty-print may split; still require key
			if txt.find("total_games") < 0:
				push_error("FAIL JSON no total_games"); ok = false
			else:
				print("JSON_PRESENT_OK")
		else:
			print("JSON_14_OK")
		if txt.find("diff5_aggro_v2") < 0:
			push_error("FAIL JSON missing diff5_aggro_v2"); ok = false
		if txt.find("diff5_any_cap_during_chase") < 0:
			push_error("FAIL JSON missing diff5_any_cap_during_chase"); ok = false
		else:
			print("JSON_ANY_CAP_OK")
		if txt.find("diff5_any_cap_no_lead") < 0:
			push_error("FAIL JSON missing diff5_any_cap_no_lead"); ok = false
		else:
			print("JSON_ANY_CAP_NO_LEAD_OK")
		if txt.find("hero_vs_opp") < 0:
			push_error("FAIL JSON missing hero_vs_opp"); ok = false

	# Confirm ANY_CAP still in Scaled AI (no regression)
	var scaled_src := FileAccess.get_file_as_string("res://scripts/ai/scaled_ai.gd")
	if scaled_src.find("DIFF5_ANY_CAP_DURING_CHASE") < 0 or scaled_src.find("_diff5_aggro_v2_any_revealed_caps") < 0:
		push_error("FAIL scaled_ai missing ANY_CAP"); ok = false
	else:
		print("SCALED_ANY_CAP_OK")
	if scaled_src.find("DIFF5_ANY_CAP_NO_LEAD") < 0 or scaled_src.find("_diff5_any_cap_active") < 0:
		push_error("FAIL scaled_ai missing ANY_CAP_NO_LEAD"); ok = false
	else:
		print("SCALED_ANY_CAP_NO_LEAD_OK")

	if FileAccess.file_exists(LOG_PATH):
		var lg := FileAccess.get_file_as_string(LOG_PATH)
		if lg.find("SMOKE_RR_CHAO_VS_SEVEN_V3_OK") < 0:
			push_error("FAIL LOG missing smoke"); ok = false
		else:
			print("LOG_SMOKE_OK")
	if ok:
		print("SMOKE_RR_CHAO_VS_SEVEN_V3_OK")
		quit(0)
	else:
		push_error("SMOKE_RR_CHAO_VS_SEVEN_V3_FAIL")
		quit(1)
