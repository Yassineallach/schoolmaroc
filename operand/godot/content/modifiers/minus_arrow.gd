extends "res://core/effect.gd"
## Minus Arrow: +50 Chips per − in the line.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 50 * op_count(ctx, "-")} if op_count(ctx, "-") > 0 else {}
