extends "res://core/effect.gd"
## Prime Chip: +30 Chips per scored prime digit.

func on_tile_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 30} if is_prime(ctx["tile"], ctx) else {}
