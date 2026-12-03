extends "res://core/effect.gd"

func on_run_start(run) -> void:
	run.params["plays"] += 1
