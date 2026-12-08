extends "res://core/effect.gd"
## Isotope: ×3 Mult; 1 in 1000 chance to decay at the end of each round.

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	return {"x_mult": 3.0}


func on_round_end(ctx: Dictionary) -> Dictionary:
	if ctx["run"].rng.chance("isotope", 1000, ctx["run"].prob_mult()):
		state["destroyed"] = true
	return {}
