extends "res://core/effect.gd"
## Escape Velocity: earn $1 at the end of each round, +$2 more for every Boss beaten while held.

func on_round_end(ctx: Dictionary) -> Dictionary:
	if ctx["run"].blind == 2:
		state["bosses"] = int(state.get("bosses", 0)) + 1
	return {"dollars": 1 + 2 * int(state.get("bosses", 0))}
