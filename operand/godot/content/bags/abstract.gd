extends "res://core/effect.gd"
## Abstract Rules: +1 Relic slot, −1 Rewrite.
func on_run_start(run) -> void:
	run.params["mod_slots"] += 1
	run.params["rewrites"] -= 1
