extends "res://core/effect.gd"
## Diminishing Returns: ×1.75 Mult, ×0.01 less per digit erased; used up at ×1.

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	return {"x_mult": float(state.get("x", 1.75))}


func on_digits_erased(ctx: Dictionary) -> void:
	state["x"] = float(state.get("x", 1.75)) - 0.01 * ctx["digits"].size()
	if float(state["x"]) <= 1.0:
		state["destroyed"] = true
