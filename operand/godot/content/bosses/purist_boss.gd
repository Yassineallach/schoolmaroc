extends "res://core/effect.gd"
## The Purist: every line must make a Pattern.

func validate_line(ctx: Dictionary) -> String:
	return "the line needs a Pattern" if ctx["pattern"] == "scatter" else ""
