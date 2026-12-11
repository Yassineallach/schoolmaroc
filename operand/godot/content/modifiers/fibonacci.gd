extends "res://core/effect.gd"

func on_tile_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 5} if ctx["tile"] in [1, 2, 3, 5, 8] else {}
