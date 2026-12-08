extends "res://core/effect.gd"
## Polynomial: ×3 Mult if the line uses 3 or more operator types.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var kinds := {}
	for o in ctx["ops"]:
		kinds[o] = true
	return {"x_mult": 3.0} if kinds.size() >= 3 else {}
