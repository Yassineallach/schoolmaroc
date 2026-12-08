extends "res://core/effect.gd"
## Accrual: its sell value rises by $3 at the end of each round.

func on_round_end(_ctx: Dictionary) -> Dictionary:
	state["extra_value"] = int(state.get("extra_value", 0)) + 3
	return {}
