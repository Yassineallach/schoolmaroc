extends "res://core/effect.gd"
## Divergence: when a Minor or Major Challenge starts, gains ×0.5 Mult and destroys a random other
## Relic (never a Constant one).

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	var x: float = float(state.get("x", 1.0))
	return {"x_mult": x} if x > 1.0 else {}


func on_blind_start(ctx: Dictionary) -> void:
	var run = ctx["run"]
	if run.blind >= 2:
		return
	state["x"] = float(state.get("x", 1.0)) + 0.5
	var others: Array = run.modifiers.filter(func(m): return m != self and not run.is_constant(m))
	if not others.is_empty():
		run.modifiers.erase(run.rng.pick("anomaly", others))
