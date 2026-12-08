extends "res://core/effect.gd"
## Doublet: +8 Mult if the line contains Evens or Odds.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 8} if ctx["contains"].has("parity") else {}
