extends "res://core/effect.gd"

func on_tile_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 20, "mult": 4} if ctx["tile"] == 1 else {}
