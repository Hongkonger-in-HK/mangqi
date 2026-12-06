## Smoke 2026-11-21 15:32: restore orbit camera + wooden slab; keep Jacky top + lishu + classic HUD.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error("FAIL " + msg)
	print("SMOKE_STACK_ORBIT_20261121_FAIL ", msg)
	quit(1)

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

func _run() -> void:
	print("SMOKE_STACK_ORBIT_20261121_BEGIN")
	MangqiArtTheme.ensure_ui_font()
	var ui_script: Script = load("res://scripts/ui/stack_main_ui.gd")
	_assert(ui_script != null, "load stack_main_ui")
	var ui: Control = ui_script.new()
	root.add_child(ui)
	await process_frame
	await process_frame
	ui.configure_character(MangqiCornerCast.Id.AJI)
	ui.start_configured_match(MangqiStackSession.Mode.PVAI)
	await process_frame
	await process_frame
	await process_frame

	_assert(ui._board != null and ui._board.board_init_ok, "board init")
	var b = ui._board
	_assert(is_equal_approx(b._orbit_yaw, 0.55), "default yaw 0.55")
	_assert(is_equal_approx(b._orbit_pitch, 0.95), "default pitch 0.95")
	_assert(is_equal_approx(b._orbit_dist, 7.2), "default dist 7.2")
	_assert(is_equal_approx(b._default_yaw, 0.55) and is_equal_approx(b._default_pitch, 0.95) and is_equal_approx(b._default_dist, 7.2), "reset defaults")
	_assert(b._cam != null and is_equal_approx(b._cam.fov, 36.0), "fov 36")
	_assert(b._board_mesh != null and b._board_mesh.mesh != null, "wooden slab present")
	_assert(b._board_top != null and b._board_top.mesh != null, "Jacky top present")
	_assert(str(b.TEX_BOARD).find("board_4x4_jacky_20261121.png") >= 0, "top is Jacky board")
	_assert(str(b.TEX_BOARD).find("wood_only") < 0, "must not use wood_only as top")
	_assert(str(b.TEX_BOARD_SIDE).find("board_wood_seamless.png") >= 0, "side wood path")
	_assert(str(b.TEX_HIDDEN).find("lishu/hidden.png") >= 0, "lishu hidden")
	var side_mat := b._board_mesh.material_override as StandardMaterial3D
	_assert(side_mat != null and side_mat.albedo_texture != null, "slab uses side texture")

	# rotate_yaw / reset_camera still work
	var yaw0: float = b._orbit_yaw
	b.rotate_yaw(0.25)
	_assert(is_equal_approx(b._orbit_yaw, yaw0 + 0.25), "rotate_yaw")
	b.reset_camera()
	_assert(is_equal_approx(b._orbit_yaw, 0.55) and is_equal_approx(b._orbit_pitch, 0.95) and is_equal_approx(b._orbit_dist, 7.2), "reset_camera")

	# Classic HUD unchanged
	_assert(ui._resign_btn != null and str(ui._resign_btn.text).find("認輸") >= 0, "resign")
	_assert(ui._draw_btn != null and ui._draw_btn.disabled, "draw still disabled")
	_assert(ui._skill_btn_left != null and str(ui._skill_btn_left.text).find("窺車") >= 0, "peek label")
	_assert(str(ui._skill_btn_left.text).find("（") < 0, "peek no count")
	_assert(not ui.session.rules.color_assigned, "opening not pre-assigned")

	print("SMOKE_STACK_ORBIT_20261121_OK")
	quit(0)
