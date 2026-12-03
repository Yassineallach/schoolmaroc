extends "res://core/effect.gd"
## Efficiency Rules: $2 per unused Rewrite, no interest.
func on_run_start(run) -> void:
	run.params["money_per_rewrite"] = 2
	run.params["no_interest"] = true
