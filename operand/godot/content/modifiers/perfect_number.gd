extends "res://core/effect.gd"
## Perfect Number: if the round's first line needed exactly one written digit and it was a 6,
## create an Anomaly (if there is room).
const Anomalies = preload("res://core/anomalies.gd")

func on_line_played(ctx: Dictionary) -> void:
	var run = ctx["run"]
	if not ctx["first"] or ctx.get("written", []) != [6] or not run.cons_room():
		return
	var pool: Array = Anomalies.SPEC.keys().filter(func(a): return not Anomalies.HIDDEN.has(a))
	pool.sort()
	run.consumables.append({"id": run.rng.pick("anomaly", pool), "kind": "anomaly"})
