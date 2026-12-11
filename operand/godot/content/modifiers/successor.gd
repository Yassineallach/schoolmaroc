extends "res://core/effect.gd"
## Successor: +20 Mult if the line scores as a Run (its Pattern, not just one it contains).

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 20} if ctx["pattern"] == "sequence" else {}
