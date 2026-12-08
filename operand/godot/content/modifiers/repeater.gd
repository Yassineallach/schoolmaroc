extends "res://core/effect.gd"
## Repeater: +6 Mult if the line scores the same Pattern as the line played before it.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 6} if ctx["run"].get("last_pattern", "") == ctx["pattern"] else {}
