extends "res://core/effect.gd"
## Recurrence: +Mult equal to the times this Pattern has been played this run (this line included).

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var n: int = int(ctx["run"].get("played", {}).get("played_" + ctx["pattern"], 0)) + 1
	return {"mult": n}
