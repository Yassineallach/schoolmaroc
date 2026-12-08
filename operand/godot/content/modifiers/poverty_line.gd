extends "res://core/effect.gd"
## Poverty Line: create a Tool when a line is played with $4 or less.
const Tools = preload("res://core/tools.gd")

func on_line_played(ctx: Dictionary) -> void:
	var run = ctx["run"]
	if int(ctx["money_before"]) <= 4:
		if run.cons_room():
			var pool: Array = Tools.SPEC.keys()
			pool.sort()
			run.consumables.append({"id": run.rng.pick("tool", pool), "kind": "tool"})
