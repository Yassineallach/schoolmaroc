extends "res://core/effect.gd"
## Subtrahend: +4 Mult for each − in the line.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 4 * op_count(ctx, "-")} if op_count(ctx, "-") > 0 else {}
