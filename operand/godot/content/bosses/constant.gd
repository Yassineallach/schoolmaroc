extends "res://core/effect.gd"

func validate_line(ctx: Dictionary) -> String:
	var played: Array = ctx["run"]["round_patterns"]
	return "only %s may be played this round" % played[0] if not played.is_empty() and played[0] != ctx["pattern"] else ""
