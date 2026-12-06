## Headless: start match UI, flip first dark cell via _on_cell, assert reveal.
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(960, 640))
	var ui_script: Script = load("res://scripts/ui/main_ui.gd")
	var ui: Control = ui_script.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(ui)
	await process_frame
	await process_frame
	await process_frame

	if ui._board == null:
		push_error("SMOKE_FLIP_FAIL no _board")
		quit(1)
		return
	if not (ui._board is MangqiBoard2DView):
		push_error("SMOKE_FLIP_FAIL board is not 2D")
		quit(1)
		return

	ui._start_new(MangqiMatchSession.AiLevel.EASY, MangqiMatchSession.Mode.PVAI)
	await process_frame

	var board: MangqiBoard = ui.session.rules.board
	var fx := -1
	var fy := -1
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var p: MangqiPiece = board.get_piece(x, y)
			if p != null and not p.is_revealed:
				fx = x
				fy = y
				break
		if fx >= 0:
			break
	if fx < 0:
		push_error("SMOKE_FLIP_FAIL no dark piece")
		quit(1)
		return

	ui._on_cell(fx, fy)
	await process_frame
	var after: MangqiPiece = board.get_piece(fx, fy)
	if after == null or not after.is_revealed:
		push_error("SMOKE_FLIP_FAIL piece not revealed at %d,%d" % [fx, fy])
		quit(1)
		return
	if ui.session.rules.plies_played < 1:
		push_error("SMOKE_FLIP_FAIL plies_played=%d" % ui.session.rules.plies_played)
		quit(1)
		return

	# Simulate another flip or select after AI if needed
	print("SMOKE_FLIP_OK cell=%d,%d name=%s plies=%d board=2D" % [
		fx, fy, after.display_name(), ui.session.rules.plies_played
	])
	quit(0)
