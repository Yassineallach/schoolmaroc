extends "res://core/effect.gd"

func final_step(ctx: Dictionary, t: Dictionary) -> void:
	var seen := {}
	for d in ctx["digits"]:
		if seen.has(d):
			t["mult"] *= 0.5
			return
		seen[d] = true
	if ctx["pattern"] == "distinct":
		t["mult"] *= 2
