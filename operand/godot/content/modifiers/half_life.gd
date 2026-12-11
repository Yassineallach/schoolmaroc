extends "res://core/effect.gd"
## Half-Life: +12 Mult; 1 in 6 chance to decay at the end of each round. Once it has decayed,
## Isotope can appear and Half-Life no longer does (Run.relic_allowed).

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	return {"mult": 12}


func on_round_end(ctx: Dictionary) -> Dictionary:
	var run = ctx["run"]
	if not run.is_constant(self) and run.rng.chance("half_life", 6, run.prob_mult()):
		state["destroyed"] = true
		run.stats["half_life_decayed"] = true
	return {}
