extends "res://core/effect.gd"

func on_run_start(run) -> void:
	run.params["hand_size"] += 2
	run.params["mod_slots"] -= 1
