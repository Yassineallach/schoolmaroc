extends "res://core/effect.gd"
## Remainder: +2 Chips per empty cell left in the grid.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 2 * int(ctx["run"]["empty_cells"])} if int(ctx["run"].get("empty_cells", 0)) > 0 else {}
