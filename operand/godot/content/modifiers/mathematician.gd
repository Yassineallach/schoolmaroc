extends "res://core/effect.gd"
## Mathematician: +5 Mult per different operator used.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var kinds := {}
	for o in ctx["ops"]:
		kinds[o] = true
	return {"mult": 5 * kinds.size()}
