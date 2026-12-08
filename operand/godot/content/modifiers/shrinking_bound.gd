extends "res://core/effect.gd"
## Shrinking Bound: +5 Rewrites per round, one fewer after each round; gone at 0.

func modify_rules(rules: Dictionary) -> void:
	rules["rewrites"] += maxi(0, 5 - int(state.get("rounds", 0)))


func on_round_end(_ctx: Dictionary) -> Dictionary:
	state["rounds"] = int(state.get("rounds", 0)) + 1
	if 5 - int(state["rounds"]) <= 0:
		state["destroyed"] = true
	return {}
