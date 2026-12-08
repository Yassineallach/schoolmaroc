extends "res://core/effect.gd"
## Seventh: gains ×0.5 Mult per 7 erased this round; resets when a Challenge starts.

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	var x: float = float(state.get("x", 1.0))
	return {"x_mult": x} if x > 1.0 else {}


func on_digits_erased(ctx: Dictionary) -> void:
	var n: int = ctx["digits"].filter(func(d): return int(d) == 7).size()
	state["x"] = float(state.get("x", 1.0)) + 0.5 * n


func on_blind_start(_ctx: Dictionary) -> void:
	state["x"] = 1.0
