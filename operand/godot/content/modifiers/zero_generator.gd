extends "res://core/effect.gd"
## Zero Generator: when a Challenge starts, one random empty cell becomes a Zero cell; every line
## gains +3 Mult for each Zero cell on the grid.
func on_blind_start(ctx: Dictionary) -> void:
	ctx["run"]._place_cell_special({"coating": "zero"})
func on_line_scored(ctx: Dictionary) -> Dictionary:
	var n: int = int(ctx["run"].get("zero_cells", 0))
	return {"mult": 3 * n} if n > 0 else {}
