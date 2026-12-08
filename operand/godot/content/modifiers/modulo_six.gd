extends "res://core/effect.gd"
## Modulo Six: ×4 Mult on every 6th line played (state "n": lines played while held).

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 4.0} if (int(state.get("n", 0)) + 1) % 6 == 0 else {}


func after_line(_ctx: Dictionary) -> void:
	state["n"] = int(state.get("n", 0)) + 1
