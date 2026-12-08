extends "res://core/effect.gd"
## Law of Large Numbers: gains ×0.25 Mult each time a Probable cell pays out.

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	var x: float = float(state.get("x", 1.0))
	return {"x_mult": x} if x > 1.0 else {}


func on_probable_hit() -> void:
	state["x"] = float(state.get("x", 1.0)) + 0.25
