extends "res://core/effect.gd"

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var n: int = ctx["ops"].count("*")
	return {"mult": 3 * n} if n > 0 else {}
