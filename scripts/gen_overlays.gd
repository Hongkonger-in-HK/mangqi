extends SceneTree

func _init() -> void:
	var dir := ProjectSettings.globalize_path("res://assets/overlays")
	DirAccess.make_dir_recursive_absolute(dir)
	var fest := MangqiEndOverlay._make_festive_image()
	fest.save_png(dir.path_join("festive.png"))
	var sad := MangqiEndOverlay._make_sad_image()
	sad.save_png(dir.path_join("sad.png"))
	print("OVERLAYS_OK ", dir)
	quit(0)
