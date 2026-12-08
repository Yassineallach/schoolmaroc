extends "res://core/effect.gd"
## Obelus: +7 Mult per ÷ in the line.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 7 * op_count(ctx, "/")} if op_count(ctx, "/") > 0 else {}
