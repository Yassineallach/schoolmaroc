extends "res://core/effect.gd"
## Exponential Growth: an extra $1 of interest per $5 held (same cap as interest).

func on_round_end(ctx: Dictionary) -> Dictionary:
	var run = ctx["run"]
	if run.rules.get("no_interest", false) or run.money < 5:
		return {}
	return {"dollars": mini(run.money / 5, int(run.rules["interest_cap"]) / 5)}
