extends "res://core/effect.gd"
## Zero Sum: +25 Chips per Zero cell in the grid.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 25 * int(ctx["run"]["coatings"]["zero"])} if int(ctx["run"].get("coatings", {}).get("zero", 0)) > 0 else {}
