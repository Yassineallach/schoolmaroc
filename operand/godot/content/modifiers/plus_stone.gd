extends "res://core/effect.gd"
## Plus Stone: for each + in the line, 1 in 2 chance of ×2.5 Mult.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	if ctx["rng"] == null:
		return {}
	var x := 1.0
	for o in ctx["ops"]:
		if o == "+" and ctx["rng"].chance("plus_stone", 2, float(ctx["run"].get("prob", 1.0))):
			x *= 2.5
	return {"x_mult": x} if x > 1.0 else {}
