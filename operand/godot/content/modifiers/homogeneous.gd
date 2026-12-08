extends "res://core/effect.gd"
## Homogeneous: +80 Chips for a pure Form.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 80} if (ctx["form"] in ["sum", "product", "difference", "quotient"] and ctx["tiles"].size() >= 3) else {}
