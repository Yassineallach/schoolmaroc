extends "res://core/effect.gd"
## Final Term: every cell scores again on the last Play of the round.

func on_tile_repeat(ctx: Dictionary) -> int:
	return 1 if int(ctx["run"].get("plays_left", 0)) == 1 else 0
