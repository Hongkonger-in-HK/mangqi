extends SceneTree

func _init() -> void:
	var path := ProjectSettings.globalize_path("res://Data/accounts_smoke.json")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var svc := MangqiAccountService.new(path)
	assert(not svc.is_logged_in())
	assert(svc.register("Alice", "secret1"))
	assert(svc.is_logged_in())
	assert(int(svc.current_player["rating"]) == 1000)
	assert(not svc.register("Alice", "other"))  # duplicate
	svc.logout()
	assert(not svc.is_logged_in())
	assert(not svc.login("Alice", "wrong"))
	assert(svc.login("Alice", "secret1"))
	assert(svc.register("Bob", "pw2"))
	svc.update_current_player_rating(1200)
	svc.logout()
	svc.login("Alice", "secret1")
	svc.update_current_player_rating(900)
	var lb: Array = svc.get_leaderboard()
	assert(lb.size() == 2)
	assert(str(lb[0]["username"]) == "Bob")
	assert(int(lb[0]["rating"]) == 1200)
	print("ACCOUNT_SMOKE_OK")
	DirAccess.remove_absolute(path)
	quit(0)
