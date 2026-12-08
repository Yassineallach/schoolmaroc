extends "res://core/effect.gd"
## Toolsmith: create a Tool when a Challenge starts (if there is room).
const Tools = preload("res://core/tools.gd")

func on_blind_start(ctx: Dictionary) -> void:
	var run = ctx["run"]
	if not run.cons_room():
		return
	var pool: Array = Tools.SPEC.keys()
	pool.sort()
	run.consumables.append({"id": run.rng.pick("tool", pool), "kind": "tool"})
