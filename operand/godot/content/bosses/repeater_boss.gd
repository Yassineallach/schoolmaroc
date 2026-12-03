extends "res://core/effect.gd"

func final_step(ctx: Dictionary, t: Dictionary) -> void:
	var seen := {}
	for d in ctx["digits"]:
		if seen.has(d):
			return
		seen[d] = true
	t["mult"] *= 0.5
