extends "res://core/effect.gd"
## Squares: each scored 4 or 9 gives +10 Chips and +4 Mult.

func on_tile_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 10, "mult": 4} if ctx["tile"] in [4, 9] else {}
