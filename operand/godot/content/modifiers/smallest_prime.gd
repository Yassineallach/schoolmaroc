extends "res://core/effect.gd"
## Smallest Prime: gains +8 Chips for each 2 scored (kept); gives its Chips each line.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var c: int = int(state.get("chips", 0)) + 8 * ctx["digits"].count(2)
	return {"chips": c} if c > 0 else {}


func after_line(ctx: Dictionary) -> void:
	state["chips"] = int(state.get("chips", 0)) + 8 * ctx["digits"].count(2)
