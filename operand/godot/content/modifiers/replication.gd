extends "res://core/effect.gd"
## Replication: gains ×0.25 Mult per special cell an item adds to a grid.

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	var x: float = float(state.get("x", 1.0))
	return {"x_mult": x} if x > 1.0 else {}


func on_special_added(ctx: Dictionary) -> void:
	state["x"] = float(state.get("x", 1.0)) + 0.25 * int(ctx["n"])
