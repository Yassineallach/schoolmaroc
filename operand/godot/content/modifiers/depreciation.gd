extends "res://core/effect.gd"
## Depreciation: +20 Mult, 4 less after each round; gone at 0.

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	var m: int = 20 - 4 * int(state.get("rounds", 0))
	return {"mult": m} if m > 0 else {}


func on_round_end(_ctx: Dictionary) -> Dictionary:
	state["rounds"] = int(state.get("rounds", 0)) + 1
	if 20 - 4 * int(state["rounds"]) <= 0:
		state["destroyed"] = true
	return {}
