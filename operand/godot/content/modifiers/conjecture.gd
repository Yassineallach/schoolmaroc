extends "res://core/effect.gd"
## Conjecture: 1 in 2 chance to create a Tool when a Pack is opened.
const Tools = preload("res://core/tools.gd")

func on_pack_open(ctx: Dictionary) -> void:
	var run = ctx["run"]
	if run.rng.chance("conjecture", 2, run.prob_mult()):
		if run.cons_room():
			var pool: Array = Tools.SPEC.keys()
			pool.sort()
			run.consumables.append({"id": run.rng.pick("tool", pool), "kind": "tool"})
