extends "res://core/effect.gd"
## Dividend: each scored prime digit, 1 in 2 chance of $2.

func on_tile_scored(ctx: Dictionary) -> Dictionary:
	return {"dollars": 2} if ctx["tile"] in [2, 3, 5, 7] and ctx["rng"] != null and ctx["rng"].chance("dividend", 2) else {}
