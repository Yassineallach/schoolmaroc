extends "res://core/effect.gd"
## The Singular: lines must be played in order (across lines top to bottom, then down lines).
func modify_rules(r: Dictionary) -> void:
	r["ordered_lines"] = true
