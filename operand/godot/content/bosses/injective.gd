extends "res://core/effect.gd"

func validate_line(ctx: Dictionary) -> String:
	return "that Pattern was already played this round" if ctx["run"]["round_patterns"].has(ctx["pattern"]) else ""
