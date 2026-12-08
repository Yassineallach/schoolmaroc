extends "res://core/effect.gd"
## Orbit: 1 in 4 chance to level up the Pattern just played.

func on_line_played(ctx: Dictionary) -> void:
	var run = ctx["run"]
	if run.rng.chance("orbit", 4, run.prob_mult()):
		var key: String = "pattern:" + ctx["result"]["pattern"]
		run.levels[key] = run.levels.get(key, 1) + 1
