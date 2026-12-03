extends "res://core/effect.gd"

func on_run_start(run) -> void:
	run.params["discards"] += 1
