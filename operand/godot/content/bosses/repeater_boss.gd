extends "res://core/effect.gd"
## The Repeater: a line with the same Pattern as the line before it scores ×0.5 Mult.

func final_step(ctx: Dictionary, t: Dictionary) -> void:
	var played: Array = ctx["run"].get("round_patterns", [])
	if not played.is_empty() and played[-1] == ctx["pattern"]:
		t["mult"] *= 0.5
