extends "res://core/effect.gd"
## Survey: earn $1 at the end of each round per different Planet used this run.

func on_round_end(ctx: Dictionary) -> Dictionary:
	var n: int = ctx["run"].stats.get("planets_seen", []).size()
	return {"dollars": n} if n > 0 else {}
