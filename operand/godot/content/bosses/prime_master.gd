extends "res://core/effect.gd"

func validate_line(ctx: Dictionary) -> String:
	for d in ctx["digits"]:
		if d in [2, 3, 5, 7]:
			return ""
	return "the line needs a prime tile"
