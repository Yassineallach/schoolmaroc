extends "res://core/effect.gd"
## Standard Rules: +1 Rewrite every Challenge.
func on_run_start(run) -> void:
	run.params["rewrites"] += 1
