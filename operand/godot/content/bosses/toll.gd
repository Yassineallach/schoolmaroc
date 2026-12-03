extends "res://core/effect.gd"
## The Toll: lose $1 per digit written into a submitted line.
func on_play(ctx: Dictionary) -> Dictionary:
	return {"dollars": -int(ctx["run"]["entered"])}
