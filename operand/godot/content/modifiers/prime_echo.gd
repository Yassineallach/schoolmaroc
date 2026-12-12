extends "res://core/effect.gd"
## Prime Echo: each scored prime digit scores twice more.

func on_tile_repeat(ctx: Dictionary) -> int:
	return 2 if is_prime(ctx["tile"], ctx) else 0
