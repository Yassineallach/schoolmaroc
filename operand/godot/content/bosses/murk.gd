extends "res://core/effect.gd"
## The Murk: after each submitted line, the targets of the lines crossing it are hidden until
## those lines are full.

func on_play(_ctx: Dictionary) -> Dictionary:
	return {"hide_crossing": true}
