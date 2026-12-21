extends SceneTree
## Starts the main scene with a test beside it: the touch driver, or the one named by "node=".


func _initialize() -> void:
	var beside := "driver"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("node="):
			beside = a.substr(5)
	change_scene_to_file.call_deferred("res://src/main.tscn")
	root.add_child.call_deferred(load("res://tests/%s.gd" % beside).new())
