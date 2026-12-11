extends "res://core/effect.gd"
## Runner: +16 Mult if the line contains a Run.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 16} if ctx["contains"].has("sequence") else {}
