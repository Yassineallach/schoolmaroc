extends "res://core/effect.gd"
## Perfect Square: gains +10 Chips when a line of exactly 4 cells is played (this one included).

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var c: int = int(state.get("chips", 0)) + (10 if ctx["tiles"].size() == 4 else 0)
	return {"chips": c} if c > 0 else {}


func after_line(ctx: Dictionary) -> void:
	if ctx["tiles"].size() == 4:
		state["chips"] = int(state.get("chips", 0)) + 10
