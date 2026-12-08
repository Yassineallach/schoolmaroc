extends "res://core/effect.gd"
## Factorial: ×1.5 Mult if the target is 1, 2, 6, 24, 120 or 720.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 1.5} if int(ctx["run"].get("target", 0)) in [1, 2, 6, 24, 120, 720] else {}
