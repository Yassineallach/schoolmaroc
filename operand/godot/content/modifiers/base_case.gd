extends "res://core/effect.gd"
## Base Case: create a Tool when a line containing a Run with a 1 is played.
const Tools = preload("res://core/tools.gd")

func on_line_played(ctx: Dictionary) -> void:
	var run = ctx["run"]
	var res: Dictionary = ctx["result"]
	if (res["pattern"] == "sequence" or res["contains"].has("sequence")) and res["analysis"]["numbers"].has(1):
		if run.cons_room():
			var pool: Array = Tools.SPEC.keys()
			pool.sort()
			run.consumables.append({"id": run.rng.pick("tool", pool), "kind": "tool"})
