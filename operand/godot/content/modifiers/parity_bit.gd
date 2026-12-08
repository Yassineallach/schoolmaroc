extends "res://core/effect.gd"
## Parity Bit: +12 Mult if the line scores as Evens or Odds.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 12} if ctx["pattern"] == "parity" else {}
