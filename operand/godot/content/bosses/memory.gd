extends "res://core/effect.gd"
## The Memory: junction cells (digits locked in earlier this Ante) score nothing.

func debuff_tile(ctx: Dictionary) -> bool:
	return ctx["tile_data"].get("junction", false)
