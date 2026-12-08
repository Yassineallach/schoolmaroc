extends "res://core/effect.gd"
## Qualification: ×3 Mult if the grid has 4 or more special cells.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 3.0} if int(ctx["run"].get("specials", 0)) >= 4 else {}
