extends "res://core/effect.gd"

func on_run_start(run) -> void:
	run.set_bag_digits([1, 4, 6, 8, 9], 5)
