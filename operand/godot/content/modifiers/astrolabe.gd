extends "res://core/effect.gd"
## Astrolabe: ×0.1 Mult per Planet used this run.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var n: int = int(ctx["run"].get("planets_used", 0))
	return {"x_mult": 1.0 + 0.1 * n} if n > 0 else {}
