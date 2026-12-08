extends "res://core/effect.gd"
## Composite Streak: +1 Mult per line in a row with no prime digit; a prime resets it.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	if ctx["digits"].any(func(d): return d in [2, 3, 5, 7]):
		return {}
	return {"mult": int(state.get("n", 0)) + 1}


func after_line(ctx: Dictionary) -> void:
	state["n"] = 0 if ctx["digits"].any(func(d): return d in [2, 3, 5, 7]) else int(state.get("n", 0)) + 1
