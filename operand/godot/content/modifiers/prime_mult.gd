extends "res://core/effect.gd"
## Prime Mult: +5 Mult per scored prime digit.

func on_tile_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 5} if ctx["tile"] in [2, 3, 5, 7] else {}
