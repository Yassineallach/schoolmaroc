extends "res://core/effect.gd"
## Shard Count: gains ×0.75 Mult per Crystal cell shattered.

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	var x: float = float(state.get("x", 1.0))
	return {"x_mult": x} if x > 1.0 else {}


func on_shattered(ctx: Dictionary) -> void:
	state["x"] = float(state.get("x", 1.0)) + 0.75 * int(ctx["n"])
