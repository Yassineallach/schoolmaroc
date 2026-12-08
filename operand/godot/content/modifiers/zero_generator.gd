extends "res://core/effect.gd"
## Zero Generator: when a Challenge starts, one random empty cell becomes a Zero cell.

func on_blind_start(ctx: Dictionary) -> void:
	ctx["run"]._place_cell_special({"coating": "zero"})
