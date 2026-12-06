## Deprecated: independent AiLevel.GROK removed 2026-10-18.
## Use smoke_rename_grok.gd (Mid UI = Grok / MangqiMidAi).
## Historical policy checks for MangqiGrokAi live in grok_ai.gd (file kept, not wired).
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SMOKE_GROK_SKIPPED independent_Grok_removed see SMOKE_RENAME_GROK_OK")
	quit(0)
