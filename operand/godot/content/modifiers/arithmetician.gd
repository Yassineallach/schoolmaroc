extends "res://core/effect.gd"
## Arithmetician: +15 Mult if the line scores as a Step.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 15} if ctx["pattern"] == "progression" else {}
