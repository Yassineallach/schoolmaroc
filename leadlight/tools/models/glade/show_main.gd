extends SceneTree


func _initialize() -> void:
	root.add_child.call_deferred(load("res://tools/models/glade/show.gd").new())
