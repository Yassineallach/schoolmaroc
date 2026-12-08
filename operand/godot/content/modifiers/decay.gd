extends "res://core/effect.gd"
## Decay: +100 Chips, 5 fewer after each line played; gone at 0.

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	var c: int = 100 - 5 * int(state.get("n", 0))
	return {"chips": c} if c > 0 else {}


func after_line(_ctx: Dictionary) -> void:
	state["n"] = int(state.get("n", 0)) + 1
	if 100 - 5 * int(state["n"]) <= 0:
		state["destroyed"] = true
