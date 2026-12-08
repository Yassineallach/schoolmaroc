extends "res://core/effect.gd"
## Chalkboard: ×3 Mult if every pending digit outside the line is even (needs at least one).

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var vals: Array = ctx["held"].map(func(h): return int(h["value"]))
	return {"x_mult": 3.0} if not vals.is_empty() and vals.all(func(v): return v % 2 == 0) else {}
