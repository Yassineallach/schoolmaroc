extends SceneTree
## Sows trees, boulders and bushes over the drawn islands and prints them for src/world/greenery.gd.
## Nothing it adds blocks a way or hides a pane from the resting camera.
## Usage: godot --headless -s tools/sow.gd -- out.txt island...


func _initialize() -> void:
	root.add_child.call_deferred(load("res://tools/sower.gd").new())
