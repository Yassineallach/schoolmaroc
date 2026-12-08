extends "res://core/effect.gd"
## Uniformity: ×2 Mult for a pure Form.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 2.0} if (ctx["form"] in ["sum", "product", "difference", "quotient"] and ctx["tiles"].size() >= 3) else {}
