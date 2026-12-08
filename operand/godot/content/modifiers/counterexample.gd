extends "res://core/effect.gd"
## Counterexample: sell it during a Boss Challenge to switch the Boss ability off for that Challenge.

func on_sell(ctx: Dictionary) -> Dictionary:
	var run = ctx["run"]
	if run.phase == "round" and run.blind == 2:
		run.boss_off = true
		run._best_cache = {}
	return {}
