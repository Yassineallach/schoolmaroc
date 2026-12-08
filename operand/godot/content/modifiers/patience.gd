extends "res://core/effect.gd"
## Patience: earn $2 per Rewrite left if no Rewrite was used this round.

func on_round_end(ctx: Dictionary) -> Dictionary:
	var run = ctx["run"]
	if run.rewrites_this_round > 0 or run.rewrites_left <= 0:
		return {}
	return {"dollars": 2 * run.rewrites_left}
