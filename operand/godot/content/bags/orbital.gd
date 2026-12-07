extends "res://core/effect.gd"
## Orbital Rules: start with the Parallax Theorem (Orbit Packs always offer the Planet of your
## most played Pattern); one consumable slot fewer.
func on_run_start(run) -> void:
	run.theorems.append("parallax")
	run._apply_theorem("parallax")
	run.params["consumable_slots"] = maxi(0, run.params["consumable_slots"] - 1)
