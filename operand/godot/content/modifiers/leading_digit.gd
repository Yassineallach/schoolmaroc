extends "res://core/effect.gd"

func on_tile_repeat(ctx: Dictionary) -> int:
	return 2 if ctx["tile_index"] == 0 else 0
