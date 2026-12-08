extends "res://core/effect.gd"
## Liquidity: gains ×0.25 Mult per Relic sold; resets after a Boss.

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	var x: float = float(state.get("x", 1.0))
	return {"x_mult": x} if x > 1.0 else {}


func on_item_sold(_ctx: Dictionary) -> void:
	state["x"] = float(state.get("x", 1.0)) + 0.25


func on_round_end(ctx: Dictionary) -> Dictionary:
	if ctx["run"].blind == 2:
		state["x"] = 1.0
	return {}
