extends "res://core/effect.gd"
## Monotonic: gains +15 Chips each time a Run (Sequence) is played (this line included).

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var c: int = int(state.get("chips", 0)) + (15 if ctx["contains"].has("sequence") else 0)
	return {"chips": c} if c > 0 else {}


func after_line(ctx: Dictionary) -> void:
	if ctx["contains"].has("sequence"):
		state["chips"] = int(state.get("chips", 0)) + 15
