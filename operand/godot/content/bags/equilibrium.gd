extends "res://core/effect.gd"

func on_run_start(run) -> void:
	run.params["req_mult"] *= 2


func final_step(_ctx: Dictionary, t: Dictionary) -> void:
	var mean := (float(t["chips"]) + float(t["mult"])) / 2.0
	t["chips"] = int(floor(mean))
	t["mult"] = int(floor(mean))
