extends "res://core/effect.gd"

func validate_line(ctx: Dictionary) -> String:
	return "place at least 3 tiles from your hand" if ctx["run"]["placed_from_hand"] < 3 else ""
