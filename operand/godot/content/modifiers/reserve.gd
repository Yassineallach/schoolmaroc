extends "res://core/effect.gd"
## Reserve: +30 Chips for each Rewrite remaining.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 30 * int(ctx["run"]["rewrites_left"])} if int(ctx["run"].get("rewrites_left", 0)) > 0 else {}
