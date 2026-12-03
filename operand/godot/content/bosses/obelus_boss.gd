extends "res://core/effect.gd"

func validate_line(ctx: Dictionary) -> String:
	return "" if ctx["ops"].has("/") else "the line must use ÷"
