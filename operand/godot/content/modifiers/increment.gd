extends "res://core/effect.gd"
## Increment: gains +5 Chips for every cell scored, kept for the run; gives its Chips each line.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var c: int = int(state.get("chips", 0)) + 5 * ctx["tiles"].size()
	return {"chips": c}


func after_line(ctx: Dictionary) -> void:
	state["chips"] = int(state.get("chips", 0)) + 5 * ctx["tiles"].size()
