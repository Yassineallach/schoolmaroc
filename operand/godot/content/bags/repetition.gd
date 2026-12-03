extends "res://core/effect.gd"
## Repetition Rules: odd digits only; Pair, Triple and Quad start at level 2.
func on_run_start(run) -> void:
	run.allowed_digits = [1, 3, 5, 7, 9]
	for p in ["pair", "triple", "quad"]:
		run.levels["pattern:" + p] = 2
