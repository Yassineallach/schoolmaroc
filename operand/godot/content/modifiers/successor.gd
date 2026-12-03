extends "res://core/effect.gd"

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 12} if ctx["contains"].has("sequence") else {}
