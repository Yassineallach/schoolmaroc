extends SceneTree
## Starts the main scene with the touch driver beside it.


func _initialize() -> void:
	change_scene_to_file.call_deferred("res://src/main.tscn")
	root.add_child.call_deferred(load("res://tests/driver.gd").new())
