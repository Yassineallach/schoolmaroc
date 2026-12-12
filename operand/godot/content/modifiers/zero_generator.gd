extends "res://core/effect.gd"
## Zero Generator: when a Challenge starts, one random empty cell becomes a Zero cell; earn $2
## at the end of each Challenge.
func on_blind_start(ctx: Dictionary) -> void:
	ctx["run"]._place_cell_special({"coating": "zero"})
func on_round_end(_ctx: Dictionary) -> Dictionary:
	return {"dollars": 2}
