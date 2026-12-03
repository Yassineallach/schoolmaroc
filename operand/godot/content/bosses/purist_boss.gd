extends "res://core/effect.gd"

func validate_line(ctx: Dictionary) -> String:
	var seen := {}
	for d in ctx["digits"]:
		if seen.has(d):
			return "repeated digits are forbidden"
		seen[d] = true
	return ""
