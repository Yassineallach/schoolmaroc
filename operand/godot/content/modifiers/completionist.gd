extends "res://core/effect.gd"
## Completionist: gains ×0.5 Mult each time the whole open area is cleared (every open line played).

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	var x: float = float(state.get("x", 1.0))
	return {"x_mult": x} if x > 1.0 else {}


func on_grid_complete(_ctx: Dictionary) -> void:
	state["x"] = float(state.get("x", 1.0)) + 0.5
