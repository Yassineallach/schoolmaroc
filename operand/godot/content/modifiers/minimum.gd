extends "res://core/effect.gd"
## Minimum: adds 2× the lowest pending digit (outside the line) to Mult.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var vals: Array = ctx["held"].map(func(h): return int(h["value"]))
	if vals.is_empty():
		return {}
	return {"mult": 2 * vals.min()}
