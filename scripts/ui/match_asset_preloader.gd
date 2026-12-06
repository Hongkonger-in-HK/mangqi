## Threaded preload of large match textures (HUD blur, buttons, busts, stack faces).
## Uses ResourceLoader.load_threaded_request and polls every frame.
## Works when web thread_support=false (request still queues; poll until loaded).
class_name MangqiMatchAssetPreloader
extends RefCounted

const BG_BLUR := "res://assets/ui/classic_hud_chrome/Gemini-hud-bg-classic-blur.png"
const BG_FALLBACK := "res://assets/ui/classic_hud_chrome/Gemini-hud-bg-classic.png"
const BTN_RESIGN := "res://assets/ui/classic_hud_chrome/Gemini-hud-btn-resign.png"
const BTN_DRAW := "res://assets/ui/classic_hud_chrome/Gemini-hud-btn-draw.png"
const BTN_OPTIONS := "res://assets/ui/classic_hud_chrome/Gemini-hud-btn-options.png"
const BTN_ACTION := "res://assets/ui/classic_hud_chrome/Gemini-hud-btn-action.png"
const SKILL_ORANGE := "res://assets/ui/classic_hud_chrome/Gemini-hud-skill-shell-orange-v6.png"
const SKILL_PURPLE := "res://assets/ui/classic_hud_chrome/Gemini-hud-skill-shell-purple-v6.png"
const SKILL_TRAY := "res://assets/ui/classic_hud_chrome/Gemini-hud-skill-tray.png"
const BUST_DIR := "res://assets/ui/hud_student_busts_20261114/"
const TEX_BOARD := "res://assets/stack/board/board_4x4_jacky_20261121.png"
const TEX_BOARD_SIDE := "res://assets/stack/board/board_wood_seamless.png"
const TEX_SIDE := "res://assets/stack/piece/piece_side_albedo.png"
const TEX_WOOD_TOP := "res://assets/stack/piece/piece_wood_top_albedo.png"
const TEX_HIDDEN := "res://assets/pieces/lishu/hidden.png"
const TEX_LISHU_DIR := "res://assets/pieces/lishu/"

static var cache: Dictionary = {}
## Paths that were fetched with a synchronous load() after preload started.
static var sync_loads: PackedStringArray = []
static var used_threaded_request: bool = false
static var last_progress: float = 0.0
## Set during school/tournament enter so stack spreads SubViewport/mesh work.
static var prefer_deferred_stack: bool = false

var _paths: PackedStringArray = []
var _requested: Dictionary = {}
var _done: int = 0
var _started: bool = false
var _finished: bool = false


static func hud_button_paths() -> PackedStringArray:
	return PackedStringArray([BTN_RESIGN, BTN_DRAW, BTN_OPTIONS, BTN_ACTION, SKILL_ORANGE, SKILL_PURPLE, SKILL_TRAY])


static func hud_blur_paths() -> PackedStringArray:
	return PackedStringArray([BG_BLUR, BG_FALLBACK])


static func bust_paths() -> PackedStringArray:
	return PackedStringArray([
		BUST_DIR + "jinjin.png",
		BUST_DIR + "aji.png",
		BUST_DIR + "letian.png",
		BUST_DIR + "longge.png",
		BUST_DIR + "grok.png",
	])


static func stack_face_paths() -> PackedStringArray:
	var faces := PackedStringArray([
		TEX_BOARD, TEX_BOARD_SIDE, TEX_SIDE, TEX_WOOD_TOP, TEX_HIDDEN,
		TEX_LISHU_DIR + "red-shi.png",
		TEX_LISHU_DIR + "red-ju.png",
		TEX_LISHU_DIR + "red-ma.png",
		TEX_LISHU_DIR + "red-pao.png",
		TEX_LISHU_DIR + "red-shi-advisor.png",
		TEX_LISHU_DIR + "red-xiang.png",
		TEX_LISHU_DIR + "red-bing.png",
		TEX_LISHU_DIR + "black-jiang.png",
		TEX_LISHU_DIR + "black-ju.png",
		TEX_LISHU_DIR + "black-ma.png",
		TEX_LISHU_DIR + "black-pao.png",
		TEX_LISHU_DIR + "black-shi.png",
		TEX_LISHU_DIR + "black-xiang.png",
		TEX_LISHU_DIR + "black-zu.png",
	])
	return faces


static func is_tracked_path(path: String) -> bool:
	if path == BG_BLUR or path == BG_FALLBACK:
		return true
	if path in hud_button_paths():
		return true
	if path in bust_paths():
		return true
	if path in stack_face_paths():
		return true
	return false


static func note_sync_load(path: String) -> void:
	if is_tracked_path(path):
		sync_loads.append(path)


static func get_cached(path: String) -> Texture2D:
	if cache.has(path):
		var v = cache[path]
		return v as Texture2D if v is Texture2D else null
	if ResourceLoader.has_cached(path):
		var res: Resource = ResourceLoader.load(path)
		if res is Texture2D:
			cache[path] = res
			return res as Texture2D
	return null


static func take_cached_or_null(path: String) -> Texture2D:
	# Enter-path helper: never starts a new sync load of a tracked texture.
	return get_cached(path)


func start_for_mode(mode: int) -> void:
	# mode: 0 classic, 1 four, 2 stereo, 3 冚. Stereo textures first when relevant.
	sync_loads = PackedStringArray()
	used_threaded_request = false
	last_progress = 0.0
	_paths = PackedStringArray()
	_requested.clear()
	_done = 0
	_started = true
	_finished = false
	if mode == 2:
		_append_unique(stack_face_paths())
	_append_unique(hud_blur_paths())
	_append_unique(hud_button_paths())
	_append_unique(bust_paths())
	if mode != 2:
		# Other modes still may open later; do not block on stack faces here.
		pass
	for p in _paths:
		_request(p)


func _append_unique(arr: PackedStringArray) -> void:
	for p in arr:
		if p in _paths:
			continue
		if not ResourceLoader.exists(p) and not FileAccess.file_exists(ProjectSettings.globalize_path(p)):
			# Skip missing; do not stall the bar.
			continue
		_paths.append(p)


func _request(path: String) -> void:
	var already := get_cached(path)
	if already != null:
		_requested[path] = true
		_done += 1
		return
	var err: int = ResourceLoader.load_threaded_request(path)
	used_threaded_request = true
	_requested[path] = err == OK
	if err != OK:
		# Fall back later via poll; count as requested so we can finish.
		_requested[path] = false


func poll() -> bool:
	if not _started:
		return false
	if _finished:
		return true
	for p in _paths:
		if cache.has(p):
			continue
		if _requested.get(p, false) == false and not cache.has(p):
			# Request failed; try one cached lookup and move on.
			var fallback := get_cached(p)
			if fallback == null and ResourceLoader.exists(p):
				# Do not sync-load on the enter path; leave missing.
				pass
			_done = mini(_done + 1, _paths.size())
			cache[p] = fallback
			continue
		var prog := []
		var st: int = ResourceLoader.load_threaded_get_status(p, prog)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			var res: Resource = ResourceLoader.load_threaded_get(p)
			if res is Texture2D:
				cache[p] = res
			_done += 1
		elif st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE or st == ResourceLoader.THREAD_LOAD_FAILED:
			_done += 1
		# THREAD_LOAD_IN_PROGRESS: keep waiting.
	if _paths.is_empty():
		last_progress = 1.0
		_finished = true
		return true
	# Recount completed to keep the bar accurate.
	var done_now := 0
	for p2 in _paths:
		if cache.has(p2) or _is_terminal_fail(p2):
			done_now += 1
	_done = done_now
	last_progress = float(_done) / float(_paths.size())
	if _done >= _paths.size():
		_finished = true
		last_progress = 1.0
		return true
	return false


func _is_terminal_fail(path: String) -> bool:
	if cache.has(path):
		return true
	if _requested.get(path, true) == false:
		return true
	var st: int = ResourceLoader.load_threaded_get_status(path)
	return st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE or st == ResourceLoader.THREAD_LOAD_FAILED


func progress() -> float:
	return last_progress


func is_finished() -> bool:
	return _finished


func path_count() -> int:
	return _paths.size()
