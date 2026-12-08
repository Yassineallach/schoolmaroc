extends "res://core/effect.gd"
## Geometer: ×2.5 Mult if the line scores as a Ratio.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 2.5} if ctx["pattern"] == "geometric" else {}
