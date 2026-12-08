extends "res://core/effect.gd"
## Obelus: +7 Mult per ÷ in the line.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 7 * ctx["ops"].count("/")} if ctx["ops"].has("/") else {}
