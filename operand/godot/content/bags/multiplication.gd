extends "res://core/effect.gd"

func on_run_start(run) -> void:
	run.levels["form:product"] = 3
	run.params["banned_ops"].append("/")
