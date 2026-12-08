extends "res://core/effect.gd"
## Spectrum Reading: create an Anomaly when a Run is played with a pure Form.
const Anomalies = preload("res://core/anomalies.gd")

func on_line_played(ctx: Dictionary) -> void:
	var run = ctx["run"]
	var res: Dictionary = ctx["result"]
	if (res["pattern"] == "sequence" or res["contains"].has("sequence")) and res["form"] in ["sum", "product", "difference", "quotient"]:
		if run.cons_room():
			var pool: Array = Anomalies.SPEC.keys().filter(func(a): return not Anomalies.HIDDEN.has(a))
			pool.sort()
			run.consumables.append({"id": run.rng.pick("anomaly", pool), "kind": "anomaly"})
