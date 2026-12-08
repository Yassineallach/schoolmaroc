extends "res://core/effect.gd"
## Annuity: earn $4 at the end of each round.

func on_round_end(_ctx: Dictionary) -> Dictionary:
	return {"dollars": 4}
