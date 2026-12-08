extends "res://core/effect.gd"
## Limit: +15 Mult when 0 Rewrites remain.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 15} if ctx["run"].has("rewrites_left") and int(ctx["run"]["rewrites_left"]) == 0 else {}
