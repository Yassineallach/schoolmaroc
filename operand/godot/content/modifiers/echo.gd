extends "res://core/effect.gd"
## Echo: every pending digit outside the line triggers its effects twice.

func on_held_repeat(_ctx: Dictionary) -> int:
	return 1
