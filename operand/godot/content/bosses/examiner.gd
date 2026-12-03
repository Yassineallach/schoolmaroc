extends "res://core/effect.gd"

func validate_line(ctx: Dictionary) -> String:
	var kinds := {}
	for op in ctx["ops"]:
		kinds[op] = true
	return "use at least two operator types" if kinds.size() < 2 else ""
