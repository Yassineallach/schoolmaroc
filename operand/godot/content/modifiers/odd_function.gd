extends "res://core/effect.gd"
## Odd Function: +31 Chips per scored odd digit.

func on_tile_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 31} if ctx["tile"] % 2 == 1 else {}
