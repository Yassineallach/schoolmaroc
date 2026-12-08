extends "res://core/effect.gd"
## Alloy: ×0.2 Mult per Iron cell in the grid.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 1.0 + 0.2 * int(ctx["run"]["coatings"]["iron_c"])} if int(ctx["run"].get("coatings", {}).get("iron_c", 0)) > 0 else {}
