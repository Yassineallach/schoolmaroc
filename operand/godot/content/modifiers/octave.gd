extends "res://core/effect.gd"
## Octave: 1 in 4 chance per scored 8 to create a Tool (if there is room).
const Tools = preload("res://core/tools.gd")

func on_line_played(ctx: Dictionary) -> void:
	var run = ctx["run"]
	for d in ctx["result"]["analysis"]["numbers"]:
		if d == 8 and run.rng.chance("octave", 4, run.prob_mult()):
			if run.cons_room():
				var pool: Array = Tools.SPEC.keys()
				pool.sort()
				run.consumables.append({"id": run.rng.pick("tool", pool), "kind": "tool"})
