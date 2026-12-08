extends "res://core/effect.gd"
## Unit Vector: +4 Mult.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 4} if true else {}
