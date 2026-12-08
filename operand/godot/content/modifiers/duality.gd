extends "res://core/effect.gd"
## Duality: ×2 Mult if the line contains Evens or Odds.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 2.0} if ctx["contains"].has("parity") else {}
