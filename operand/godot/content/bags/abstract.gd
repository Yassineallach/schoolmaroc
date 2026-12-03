extends "res://core/effect.gd"

func on_run_start(run) -> void:
	run.params["mod_slots"] += 1
	run.params["plays"] -= 1
