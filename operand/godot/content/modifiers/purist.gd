extends "res://core/effect.gd"
## Purist: ×2 Mult if the Form is All Plus (classic Kakuro).

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 2.0} if ctx["form"] == "sum" else {}
