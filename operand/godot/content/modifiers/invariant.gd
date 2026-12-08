extends "res://core/effect.gd"
## Invariant: after 2 rounds, selling it copies a random other Relic.
const Registry = preload("res://content/registry.gd")

func on_round_end(_ctx: Dictionary) -> Dictionary:
	state["rounds"] = int(state.get("rounds", 0)) + 1
	return {}


func on_sell(ctx: Dictionary) -> Dictionary:
	var run = ctx["run"]
	if int(state.get("rounds", 0)) < 2:
		return {}
	var others: Array = run.modifiers.filter(func(m): return m != self)
	if others.is_empty():
		return {}
	var src = run.rng.pick("anomaly", others)
	var copy = Registry.make("modifiers", src.data)
	copy.state = src.state.duplicate(true)
	if copy.state.get("finish", "") == "inverse":
		copy.state.erase("finish")   # the reference never copies a Negative edition
	run.modifiers.append(copy)
	return {}


func effect_text() -> String:
	var r: int = int(state.get("rounds", 0))
	return str(data.get("effect", "")) + (" (ready)" if r >= 2 else " (%d/2)" % r)
