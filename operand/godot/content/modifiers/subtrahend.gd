extends "res://core/effect.gd"
## Subtrahend: +4 Mult for each − in the line.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 4 * ctx["ops"].count("-")} if ctx["ops"].has("-") else {}
