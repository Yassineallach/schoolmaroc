extends "res://core/effect.gd"
## Rough Product: earn $1 per × in the line.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"dollars": op_count(ctx, "*")} if op_count(ctx, "*") > 0 else {}
