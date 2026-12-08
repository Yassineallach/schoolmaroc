extends "res://core/effect.gd"
## Sprinter: +100 Chips if the line contains a Run.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 100} if ctx["contains"].has("sequence") else {}
