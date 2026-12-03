extends "res://core/effect.gd"

func on_run_start(run) -> void:
	run.params["money_per_play"] = 2
	run.params["money_per_discard"] = 1
	run.params["no_interest"] = true
