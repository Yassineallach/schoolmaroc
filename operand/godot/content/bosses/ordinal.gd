extends "res://core/effect.gd"

func validate_line(ctx: Dictionary) -> String:
	var d: Array = ctx["digits"]
	for i in range(1, d.size()):
		if d[i] <= d[i - 1]:
			return "tiles must increase in reading order"
	return ""
