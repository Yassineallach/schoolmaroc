extends "res://core/effect.gd"
## Fizz: every cell scores twice for the next 10 lines, then it is used up.

func on_tile_repeat(_ctx: Dictionary) -> int:
	return 1


func after_line(_ctx: Dictionary) -> void:
	state["n"] = int(state.get("n", 0)) + 1
	if int(state["n"]) >= 10:
		state["destroyed"] = true


func effect_text() -> String:
	return "Every cell scores twice for the next %d lines." % (10 - int(state.get("n", 0)))
