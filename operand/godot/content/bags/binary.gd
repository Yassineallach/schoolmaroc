extends "res://core/effect.gd"
## Binary Rules: only powers of two can be written into the grid.
func on_run_start(run) -> void:
	run.allowed_digits = [1, 2, 4, 8]
