extends "res://core/effect.gd"
## Iteration: gains +2 Mult per shop reroll.

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	var m: int = int(state.get("mult", 0))
	return {"mult": m} if m > 0 else {}


func on_reroll(_ctx: Dictionary) -> void:
	state["mult"] = int(state.get("mult", 0)) + 2
