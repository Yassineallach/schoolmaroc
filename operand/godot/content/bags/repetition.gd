extends "res://core/effect.gd"

func on_run_start(run) -> void:
	run.set_bag_digits([1, 3, 5, 7, 9], 7)
	for p in ["pair", "triple", "quad"]:
		run.levels["pattern:" + p] = 2
