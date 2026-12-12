extends "res://core/effect.gd"
## The Eraser: after each submitted line, 2 random unplayed lines get new targets, hidden until
## those lines are full.
func on_play(_ctx: Dictionary) -> Dictionary:
	return {"rewrite_random": 2, "hide_rewritten": true}
