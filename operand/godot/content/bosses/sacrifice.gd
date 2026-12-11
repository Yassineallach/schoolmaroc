extends "res://core/effect.gd"
## The Sacrifice (Showdown): cells score nothing until you sell a Relic during the Challenge.

func debuff_tile(ctx: Dictionary) -> bool:
	return not ctx["run"].get("sacrificed", false)
