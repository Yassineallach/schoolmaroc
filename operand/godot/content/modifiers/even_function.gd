extends "res://core/effect.gd"
## Even Function: +4 Mult per scored even digit.

func on_tile_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 4} if ctx["tile"] % 2 == 0 else {}
