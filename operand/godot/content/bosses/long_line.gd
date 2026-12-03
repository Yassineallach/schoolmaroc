extends "res://core/effect.gd"
## The Long Line: a submitted line needs at least 3 digits written this turn (locked junctions do not count).
func validate_line(ctx: Dictionary) -> String:
	return "write at least 3 new digits in the line" if ctx["run"]["entered"] < 3 else ""
