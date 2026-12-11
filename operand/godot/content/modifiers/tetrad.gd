extends "res://core/effect.gd"
## Tetrad: ×3 Mult if the line contains a Ratio.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 3.0} if ctx["contains"].has("geometric") else {}
