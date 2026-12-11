extends "res://core/effect.gd"
## Half-Line: +12 Mult if the line has 3 or fewer cells.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 12} if ctx["tiles"].size() <= 3 else {}
