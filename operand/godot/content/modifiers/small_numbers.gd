extends "res://core/effect.gd"
## Small Numbers: each scored 1, 2, 3 or 4 scores again.

func on_tile_repeat(ctx: Dictionary) -> int:
	return 1 if ctx["tile"] in [1, 2, 3, 4] else 0
