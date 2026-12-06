## Screenshot: face-down pieces with blank discs (no 「暗」) + mixed revealed.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(960, 640))
	var abs_out := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(ui)
	get_root().add_child(root)

	for _i in 6:
		await process_frame

	ui._start_new(MangqiMatchSession.AiLevel.HARD, MangqiMatchSession.Mode.PVAI)
	await process_frame
	if ui._board != null:
		ui._board.set_board_color(MangqiBoard2DView.BOARD_LIGHT_WOOD)

	var board: MangqiBoard = ui.session.rules.board
	var revealed := 0
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var p: MangqiPiece = board.get_piece(x, y)
			if p == null:
				continue
			# Reveal a sparse set; leave most dark to show blank discs.
			if (x + y) % 3 == 0 and revealed < 8:
				p.is_revealed = true
				revealed += 1
			else:
				p.is_revealed = false
	ui.session.human_color = MangqiPiece.ColorSide.RED
	ui.session.ai_color = MangqiPiece.ColorSide.BLACK
	ui.session.rules.colors_assigned = true
	ui._selected = Vector2i(-1, -1)
	ui._refresh()
	ui._status.text = "暗棋：空白木碟（無「暗」字）｜Hidden 解鎖 ≥1500"

	for _j in 10:
		await process_frame

	var path := abs_out.path_join("dark_blank_discs.png")
	var img: Image = get_root().get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT_DARK_BLANK ", path)

	# Assert no button still shows 「暗」
	var has_an := false
	if ui._board != null:
		for col in ui._board._cells:
			for btn in col:
				if btn != null and str(btn.text) == "暗":
					has_an = true
	if has_an:
		push_error("FAIL: found 「暗」 glyph on board")
		quit(1)
		return
	print("DARK_BLANK_OK")
	quit(0)
