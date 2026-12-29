class_name Screen
extends Control
## What Main needs from whatever fills the screen.

signal menu_wanted

var paused := false


## Read settings and progress again, after the menu.
func refresh() -> void:
	pass


## Let go of everything that is being held.
func release_all() -> void:
	pass


## Do what the back button does here. False when there is nowhere further back to go.
func go_back() -> bool:
	return false


## Where a Toast may go: x and y of its corner, and its width.
func free_spot() -> Vector3:
	return Vector3.ZERO
