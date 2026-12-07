extends "res://core/effect.gd"
## Gauss (Legendary): every scored 8 or 9 gives ×2 Mult.

func on_tile_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 2.0} if ctx["tile"] in [8, 9] else {}
