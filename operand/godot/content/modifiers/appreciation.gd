extends "res://core/effect.gd"
## Appreciation: at the end of each round, every Relic's sell value rises by $1.

func on_round_end(ctx: Dictionary) -> Dictionary:
	for m in ctx["run"].modifiers:
		m.state["extra_value"] = int(m.state.get("extra_value", 0)) + 1
	return {}
