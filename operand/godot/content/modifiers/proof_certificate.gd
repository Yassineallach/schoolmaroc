extends "res://core/effect.gd"
## Proof Certificate: when a Challenge starts, one random empty cell gains a random Mark.

func on_blind_start(ctx: Dictionary) -> void:
	var run = ctx["run"]
	run._place_cell_special({"mark": run.rng.pick("cellpack", run.CELL_MARKS)})
