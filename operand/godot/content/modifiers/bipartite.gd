extends "res://core/effect.gd"
## Strider: +80 Chips if the line contains a Step.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 80} if ctx["contains"].has("progression") else {}
