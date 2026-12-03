extends "res://core/effect.gd"

func on_run_start(run) -> void:
	var ds := []
	for i in 36:
		ds.append(run.rng.randi_in("bag", 1, 9))
	run.set_bag_list(ds)
