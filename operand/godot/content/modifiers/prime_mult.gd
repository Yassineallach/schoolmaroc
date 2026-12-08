extends "res://core/effect.gd"
## Prime Mult: +5 Mult per scored prime digit.

func on_tile_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 5} if is_prime(ctx["tile"], ctx) else {}
