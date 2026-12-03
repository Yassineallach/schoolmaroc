extends "res://core/effect.gd"

func on_run_start(run) -> void:
	run.levels["form:sum"] = 3


## + operators give +1 Mult each, applied with the Bag step.
func final_step(ctx: Dictionary, t: Dictionary) -> void:
	t["mult"] += ctx["ops"].count("+")
