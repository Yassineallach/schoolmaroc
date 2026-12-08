extends "res://core/effect.gd"
## Random Variable: +0 to +23 Mult, uniform each line.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	if ctx["rng"] == null:
		return {}
	var m: int = ctx["rng"].randi_in("misprint", 0, 23)
	return {"mult": m} if m > 0 else {}
