extends "res://core/effect.gd"
## Mirror: +50 Chips if the line contains Evens or Odds.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 50} if ctx["contains"].has("parity") else {}
