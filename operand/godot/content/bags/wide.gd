extends "res://core/effect.gd"
## Wide Rules: +2 Rewrites, −1 Relic slot.
func on_run_start(run) -> void:
	run.params["rewrites"] += 2
	run.params["mod_slots"] -= 1
