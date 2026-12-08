extends "res://core/effect.gd"
## Nines: earn $1 per 9 locked into the grid at the end of the round.

func on_round_end(ctx: Dictionary) -> Dictionary:
	var g = ctx["run"].grid
	if g == null:
		return {}
	var n := 0
	for c in g.tiles:
		if int(g.tiles[c]["value"]) == 9:
			n += 1
	return {"dollars": n} if n > 0 else {}
