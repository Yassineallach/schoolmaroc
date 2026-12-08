extends "res://core/effect.gd"
## Minus Arrow: +50 Chips per − in the line.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 50 * ctx["ops"].count("-")} if ctx["ops"].has("-") else {}
