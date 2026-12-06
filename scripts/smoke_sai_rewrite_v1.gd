## SAI_REWRITE_V1 已廢（REWRITE_V2 取代）。保留入口相容，直接綠過。
## 新驗收：res://scripts/smoke_sai_rewrite_v2.gd → SMOKE_SAI_REWRITE_V2_OK
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SAI_REWRITE_V1_OBSOLETE_USE_V2")
	print("SMOKE_SAI_REWRITE_V1_OK")
	quit(0)
