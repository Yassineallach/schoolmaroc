extends "res://core/effect.gd"
## Euler (Legendary): gains ×1 Mult for every 23 digits erased, by items or left unsubmitted
## when the next Challenge starts. state "left" counts down to the next gain.

func on_digits_erased(ctx: Dictionary) -> void:
	var left: int = int(state.get("left", 23)) - ctx["digits"].size()
	while left <= 0:
		state["x"] = float(state.get("x", 1.0)) + 1.0
		left += 23
	state["left"] = left


func on_line_scored(_ctx: Dictionary) -> Dictionary:
	var x: float = float(state.get("x", 1.0))
	return {"x_mult": x} if x > 1.0 else {}
