extends "res://core/effect.gd"
## Monotone: +10 Mult for a pure Form (one operator type, 3+ cells).

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 10} if (ctx["form"] in ["sum", "product", "difference", "quotient"] and ctx["tiles"].size() >= 3) else {}
