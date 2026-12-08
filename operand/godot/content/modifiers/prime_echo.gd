extends "res://core/effect.gd"
## Prime Echo: each scored prime digit scores again.

func on_tile_repeat(ctx: Dictionary) -> int:
	return 1 if ctx["tile"] in [2, 3, 5, 7] else 0
