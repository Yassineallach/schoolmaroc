extends "res://core/effect.gd"
## Efficiency Rules: $2 per unused Play, $1 per unused Rewrite, no interest.
func on_run_start(run) -> void:
	run.params["money_per_play"] = 2
	run.params["money_per_rewrite"] = 1
	run.params["no_interest"] = true
