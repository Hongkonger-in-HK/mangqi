## Smoke skeleton｜D0 四角 bust（暫緩期：正式 assets 未換）。
## 金金 noborder 鎖檔並換入後改為輸出 SMOKE_D0_CHAR_BUST_OK。
## Tag (pending): SMOKE_D0_CHAR_BUST_PENDING
extends SceneTree

const DRAFT_DIR := "res://Docs/art_drafts/d0_char_bust_locked_20261109/"
const CHAR_DIR := "res://assets/ui/characters/"
const IDS: Array[String] = ["jinjin", "aji", "letian", "longge"]

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	print("SMOKE_D0_CHAR_BUST_FAIL ", msg)
	quit(1)

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

func _file_bytes(path: String) -> PackedByteArray:
	var abs_path := ProjectSettings.globalize_path(path)
	var f := FileAccess.open(abs_path, FileAccess.READ)
	_assert(f != null, "open " + path)
	return f.get_buffer(int(f.get_length()))

func _run() -> void:
	print("SMOKE_D0_CHAR_BUST_BEGIN pending_until_jinjin_noborder")

	var home_script: Script = load("res://scripts/ui/home_ui.gd")
	_assert(home_script != null, "load home_ui")
	# Path table must still point at characters/*.jpg (no path churn).
	for id_name in IDS:
		var draft_path: String = DRAFT_DIR + id_name + "_grok1.jpg"
		var asset_path: String = CHAR_DIR + id_name + ".jpg"
		_assert(
			FileAccess.file_exists(ProjectSettings.globalize_path(draft_path)) or ResourceLoader.exists(draft_path),
			"missing draft " + draft_path
		)
		_assert(
			FileAccess.file_exists(ProjectSettings.globalize_path(asset_path)) or ResourceLoader.exists(asset_path),
			"missing asset " + asset_path
		)
		# B gate: official assets must NOT already equal locked drafts (no premature swap).
		var draft_bytes: PackedByteArray = _file_bytes(draft_path)
		var asset_bytes: PackedByteArray = _file_bytes(asset_path)
		_assert(draft_bytes != asset_bytes, "premature swap detected: " + id_name)

	print("SMOKE_D0_CHAR_BUST_PENDING characters_untouched drafts_present")
	print("SMOKE_D0_CHAR_BUST_NOTE swap after jinjin_noborder + zhuge re-review")
	quit(0)
