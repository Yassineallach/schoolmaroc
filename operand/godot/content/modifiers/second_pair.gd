extends "res://core/effect.gd"
## Second Pair: gains +2 Mult each time a line containing a Step is played (this one included).

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var m: int = int(state.get("mult", 0)) + (2 if ctx["contains"].has("progression") else 0)
	return {"mult": m} if m > 0 else {}


func after_line(ctx: Dictionary) -> void:
	if ctx["contains"].has("progression"):
		state["mult"] = int(state.get("mult", 0)) + 2
