extends "res://core/effect.gd"
## Multiplier: +3 Mult per ×, and ×1.5 more if the Form is a pure Product.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var n: int = op_count(ctx, "*")
	if n == 0:
		return {}
	var e := {"mult": 3 * n}
	if ctx["form"] == "product":
		e["x_mult"] = 1.5
	return e
