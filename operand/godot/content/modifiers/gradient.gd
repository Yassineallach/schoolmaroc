extends "res://core/effect.gd"
## Gradient: +1 Mult per line submitted, −1 per Rewrite (never below 0).

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	return {"mult": int(state.get("n", 0)) + 1}


func after_line(_ctx: Dictionary) -> void:
	state["n"] = int(state.get("n", 0)) + 1


func on_rewrite(_ctx: Dictionary) -> Dictionary:
	state["n"] = maxi(0, int(state.get("n", 0)) - 1)
	return {}
