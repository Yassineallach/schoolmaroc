extends "res://core/effect.gd"
## Odd Rules: odd digits only; Step starts at level 2.
func on_run_start(run) -> void:
	run.allowed_digits = [1, 3, 5, 7, 9]
	run.levels["pattern:progression"] = 2
