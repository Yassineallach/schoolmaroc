extends "res://core/effect.gd"
## Subtrahend: +6 Mult for each − in the line.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 6 * op_count(ctx, "-")} if op_count(ctx, "-") > 0 else {}
