extends "res://core/effect.gd"

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 3.0} if ctx["contains"].has("sequence") else {}
