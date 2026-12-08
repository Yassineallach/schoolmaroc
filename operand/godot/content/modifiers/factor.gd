extends "res://core/effect.gd"

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var n: int = op_count(ctx, "*")
	return {"mult": 3 * n} if n > 0 else {}
