extends "res://core/effect.gd"
## Stepper: +10 Mult if the line contains a Step.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 10} if ctx["contains"].has("progression") else {}
