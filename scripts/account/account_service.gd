## Local account service (port of Unity Mangqi.Account.AccountService).
## Register / login, rating update, leaderboard; passwords stored as salt+SHA256 only.
class_name MangqiAccountService
extends RefCounted

const STARTING_RATING := 1000
const RATING_FLOOR := 100

## Array of Dictionaries: { username, salt, hash, rating }
var _cache: Array = []
var _store_path: String = ""
## Current logged-in profile: { "username": String, "rating": int } or empty Dictionary when guest.
var current_player: Dictionary = {}

func _init(store_path: String = "") -> void:
	if store_path.is_empty():
		_store_path = _default_store_path()
	else:
		_store_path = store_path
	_cache = _load_all()

static func _default_store_path() -> String:
	# Web: res://Data is read-only in the browser; persist under user:// (IndexedDB / localStorage).
	if OS.has_feature("web"):
		return "user://accounts.json"
	# Prefer project Data/accounts.json (writable in editor / desktop prototype).
	var project_data := ProjectSettings.globalize_path("res://Data/accounts.json")
	return project_data

func is_logged_in() -> bool:
	return not current_player.is_empty() and current_player.has("username")

func register(username: String, password: String) -> bool:
	username = _normalize_username(username)
	if username.is_empty() or password == null or password.length() == 0:
		return false
	if _find_record(username) != null:
		return false
	var hashed: Dictionary = MangqiPasswordHasher.hash_password(password)
	var rec := {
		"username": username,
		"salt": hashed["salt"],
		"hash": hashed["hash"],
		"rating": STARTING_RATING,
		"sai_triggered": [],
		"sai_deferred": -1,
	}
	_cache.append(rec)
	_persist()
	current_player = _to_profile(rec)
	return true

func login(username: String, password: String) -> bool:
	username = _normalize_username(username)
	if username.is_empty() or password == null:
		return false
	var rec = _find_record(username)
	if rec == null:
		return false
	if not MangqiPasswordHasher.verify(password, str(rec["salt"]), str(rec["hash"])):
		return false
	current_player = _to_profile(rec)
	return true

func logout() -> void:
	current_player = {}

func update_rating(username: String, new_rating: int) -> bool:
	username = _normalize_username(username)
	var rec = _find_record(username)
	if rec == null:
		return false
	rec["rating"] = _clamp_rating(new_rating)
	_persist()
	if is_logged_in() and str(current_player["username"]).to_lower() == username.to_lower():
		current_player["rating"] = rec["rating"]
	return true

func update_current_player_rating(new_rating: int) -> bool:
	if not is_logged_in():
		return false
	return update_rating(str(current_player["username"]), new_rating)

func apply_settlement_for_current_player(new_rating) -> bool:
	## new_rating may be int or null-like; Unity uses int? NewRatingRed.
	if not is_logged_in() or new_rating == null:
		return false
	return update_current_player_rating(int(new_rating))

func get_leaderboard() -> Array:
	## Returns Array of { username, rating } sorted by rating desc, then username.
	_reload_from_store()
	var list: Array = []
	for r in _cache:
		list.append(_to_profile(r))
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: int = int(a["rating"])
		var rb: int = int(b["rating"])
		if ra != rb:
			return ra > rb
		return str(a["username"]).to_lower() < str(b["username"]).to_lower()
	)
	return list

func try_verify_credentials(username: String, password: String) -> bool:
	username = _normalize_username(username)
	if username.is_empty() or password == null:
		return false
	var rec = _find_record(username)
	if rec == null:
		return false
	return MangqiPasswordHasher.verify(password, str(rec["salt"]), str(rec["hash"]))

func user_exists(username: String) -> bool:
	return _find_record(_normalize_username(username)) != null

func try_get_rating(username: String):
	var rec = _find_record(_normalize_username(username))
	if rec == null:
		return null
	return int(rec["rating"])

func _persist() -> void:
	var dir_path := _store_path.get_base_dir()
	if not dir_path.is_empty():
		DirAccess.make_dir_recursive_absolute(dir_path)
	var arr: Array = []
	for r in _cache:
		arr.append({
			"username": r["username"],
			"salt": r["salt"],
			"hash": r["hash"],
			"rating": int(r["rating"]),
			"sai_triggered": _copy_int_array(r.get("sai_triggered", [])),
			"sai_deferred": int(r.get("sai_deferred", -1)),
		})
	var json := JSON.stringify(arr)
	var f := FileAccess.open(_store_path, FileAccess.WRITE)
	if f == null:
		push_error("MangqiAccountService: cannot write %s (err %s)" % [_store_path, FileAccess.get_open_error()])
		return
	f.store_string(json)
	f.close()

func _reload_from_store() -> void:
	_cache = _load_all()

func _load_all() -> Array:
	if not FileAccess.file_exists(_store_path):
		return []
	var f := FileAccess.open(_store_path, FileAccess.READ)
	if f == null:
		return []
	var text := f.get_as_text()
	f.close()
	if text.strip_edges().is_empty():
		return []
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_ARRAY:
		return []
	var out: Array = []
	for item in parsed:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = item
		var uname := str(d.get("username", "")).strip_edges()
		if uname.is_empty():
			continue
		out.append({
			"username": uname,
			"salt": str(d.get("salt", "")),
			"hash": str(d.get("hash", "")),
			"rating": int(d.get("rating", STARTING_RATING)),
			"sai_triggered": _parse_int_array(d.get("sai_triggered", [])),
			"sai_deferred": int(d.get("sai_deferred", -1)),
		})
	return out

func _find_record(username: String):
	if username.is_empty():
		return null
	var key := username.to_lower()
	for r in _cache:
		if str(r["username"]).to_lower() == key:
			return r
	return null

static func _normalize_username(username) -> String:
	if username == null:
		return ""
	return str(username).strip_edges()

static func _clamp_rating(rating: int) -> int:
	return rating if rating >= RATING_FLOOR else RATING_FLOOR

static func _to_profile(rec: Dictionary) -> Dictionary:
	return {
		"username": str(rec["username"]),
		"rating": int(rec["rating"]),
		"sai_triggered": _copy_int_array(rec.get("sai_triggered", [])),
		"sai_deferred": int(rec.get("sai_deferred", -1)),
	}

static func _parse_int_array(v) -> Array:
	var out: Array = []
	if typeof(v) != TYPE_ARRAY:
		return out
	for item in v:
		out.append(int(item))
	return out

static func _copy_int_array(v) -> Array:
	return _parse_int_array(v)

## Elo bands 1500, 1600, 1700… that the player has reached.
static func sai_thresholds_for_rating(rating: int) -> Array:
	var out: Array = []
	var t: int = 1500
	while t <= rating:
		out.append(t)
		t += 100
	return out

func get_sai_triggered() -> Array:
	if not is_logged_in():
		return []
	var rec = _find_record(str(current_player["username"]))
	if rec == null:
		return []
	return _copy_int_array(rec.get("sai_triggered", []))

func get_sai_deferred() -> int:
	if not is_logged_in():
		return -1
	var rec = _find_record(str(current_player["username"]))
	if rec == null:
		return -1
	return int(rec.get("sai_deferred", -1))

## Lowest reached threshold not yet triggered, or -1.
func next_sai_threshold_to_offer() -> int:
	if not is_logged_in():
		return -1
	var rating: int = int(current_player["rating"])
	var triggered: Array = get_sai_triggered()
	for t in sai_thresholds_for_rating(rating):
		if not (int(t) in triggered):
			return int(t)
	return -1

func mark_sai_triggered(threshold: int) -> bool:
	if not is_logged_in() or threshold < 1500:
		return false
	var rec_any = _find_record(str(current_player.get("username", "")))
	if typeof(rec_any) != TYPE_DICTIONARY:
		return false
	var rec: Dictionary = rec_any
	var arr: Array = _copy_int_array(rec.get("sai_triggered", []))
	if not (threshold in arr):
		arr.append(threshold)
		arr.sort()
	rec["sai_triggered"] = arr
	current_player["sai_triggered"] = _copy_int_array(arr)
	_persist()
	return true

func set_sai_deferred(threshold: int) -> bool:
	if not is_logged_in():
		return false
	var rec_any = _find_record(str(current_player.get("username", "")))
	if typeof(rec_any) != TYPE_DICTIONARY:
		return false
	var rec: Dictionary = rec_any
	rec["sai_deferred"] = threshold
	current_player["sai_deferred"] = threshold
	_persist()
	return true

func clear_sai_deferred() -> bool:
	return set_sai_deferred(-1)

