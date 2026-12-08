extends "res://core/effect.gd"
## Calculator: +40 Chips if the line is a pure Sum.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 40} if ctx["form"] == "sum" else {}
