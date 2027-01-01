extends SceneTree
## Finds room for the houses, towers and garden walls of the Old Town and prints them for src/world/quarters.gd.
## Run tools/sow.gd afterwards, as trees give way to houses.
## Usage: godot --headless -s tools/settle.gd -- out.txt island...


func _initialize() -> void:
	root.add_child.call_deferred(load("res://tools/settler.gd").new())
