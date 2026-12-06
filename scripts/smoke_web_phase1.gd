## HTML/Web phase-1 smoke: no-login gates + modes（含立體入口已開｜任務 C）。
## Tags: SMOKE_WEB_NO_LOGIN_OK SMOKE_WEB_MODES_OK
## (SMOKE_WEB_EXPORT_OK is printed by scripts/smoke_web_export_http.sh after http home load.)
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ok := true
	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	var home: Control = home_script.new()
	root.add_child(home)
	await process_frame
	await process_frame

	# Exercise Web guest path without a Web binary.
	home.force_web_guest = true
	home._apply_web_ui_gates()
	# Ensure logged out
	if home.accounts != null:
		home.accounts.logout()
	home._refresh_auth_ui()

	# --- Cover → mode select without login ---
	home._on_cover_solo_game()
	await process_frame
	if home._solo_login_wrap != null and home._solo_login_wrap.visible:
		push_error("FAIL web guest cover still shows solo login")
		ok = false
	if home._mode_select_panel == null or not home._mode_select_panel.visible:
		push_error("FAIL web guest cover did not open mode select")
		ok = false

	# 任務 C：立體可點（測試版），不再 disabled／即將推出
	if home._mode_stack_btn == null or home._mode_stack_btn.disabled:
		push_error("FAIL stereo button still disabled on web guest")
		ok = false
	if home._mode_stack_btn and "測試版" not in home._mode_stack_btn.text:
		push_error("FAIL stereo button text %s" % home._mode_stack_btn.text)
		ok = false
	if home._mode_stack_btn and "即將推出" in home._mode_stack_btn.text:
		push_error("FAIL stereo still 即將推出")
		ok = false
	home._on_choose_stack_mode()
	await process_frame
	if home._stack_setup_panel == null or not home._stack_setup_panel.visible:
		push_error("FAIL stereo setup did not open on web guest")
		ok = false

	# Diff menus: no 隱藏, default Grok
	home._refresh_setup_diff_options()
	home._refresh_four_diff_options()
	home._refresh_kam_diff_options()
	var classic: Array = []
	for i in home._setup_diff.item_count:
		classic.append(home._setup_diff.get_item_text(i))
	# WEB_THREE：經典＝超 Sai／難5／Grok；預設超 Sai
	if classic != ["超 Sai", "難5", "Grok"]:
		push_error("FAIL classic menu %s" % str(classic))
		ok = false
	if home._setup_diff.get_selected_id() != int(MangqiMatchSession.AiLevel.CHAO_SAI):
		push_error("FAIL classic default not 超 Sai got %s" % home._setup_diff.get_selected_id())
		ok = false

	# --- Classic open without login ---
	home._on_choose_classic_mode()
	await process_frame
	# character select → continue to setup then start PvAI
	if home._character_select_panel and home._character_select_panel.visible:
		# Jump to setup like confirming character
		home._character_select_panel.visible = false
		home._refresh_setup_diff_options()
		home._set_setup_mode(0)
		home._setup_panel.visible = true
	await process_frame
	home._on_setup_start()
	await process_frame
	await process_frame
	if home._match_host == null or not home._match_host.visible:
		push_error("FAIL classic match host not visible after guest start")
		ok = false
	if home._match_ui == null or not home._match_ui.visible:
		# match_ui may be created deferred
		await process_frame
		await process_frame
	if home.accounts.is_logged_in():
		push_error("FAIL classic start unexpectedly logged in")
		ok = false

	# Back home, open four without login
	home._show_home()
	home.force_web_guest = true
	home._apply_web_ui_gates()
	home._open_mode_select_from_cover()
	home._on_choose_four_mode()
	await process_frame
	home._set_four_setup_mode(0)
	home._on_four_setup_start()
	await process_frame
	await process_frame
	# Four may go to cast panel first
	if home._four_cast_panel != null and home._four_cast_panel.visible:
		# Accept cast flow as "entered four"
		pass
	elif home._four_match_ui != null and home._four_match_ui.visible:
		pass
	elif home._four_setup_panel != null and home._four_setup_panel.visible:
		push_error("FAIL four still on setup after start (guest)")
		ok = false
	else:
		# cast or match should be up
		if home._match_host == null or not home._match_host.visible:
			if home._four_cast_panel == null or not home._four_cast_panel.visible:
				push_error("FAIL four did not advance from setup as guest")
				ok = false

	# Kam without login
	home._show_home()
	home.force_web_guest = true
	home._apply_web_ui_gates()
	home._open_mode_select_from_cover()
	home._on_choose_kam_mode()
	await process_frame
	if home.has_method("_set_kam_setup_mode"):
		home.call("_set_kam_setup_mode", 0)
	home._on_kam_setup_start()
	await process_frame
	await process_frame
	if home._kam_match_ui == null or not home._kam_match_ui.visible:
		if home._match_host == null or not home._match_host.visible:
			push_error("FAIL kam match not opened as guest")
			ok = false

	# Account path for web feature is tested via static when feature present;
	# also verify user:// choice when feature simulated by reading source contract:
	var svc_script: Script = load("res://scripts/account/account_service.gd")
	# Instantiating uses desktop path here; just ensure service constructs without crash.
	var svc = svc_script.new()
	if svc == null:
		push_error("FAIL account service null")
		ok = false

	if ok:
		print("SMOKE_WEB_NO_LOGIN_OK guest cover→classic/four/kam without login")
		print("SMOKE_WEB_MODES_OK classic+four+kam+stack enter; stereo 測試版/enabled")
		quit(0)
	else:
		print("SMOKE_WEB_PHASE1_FAIL")
		quit(1)
