extends "res://core/effect.gd"
## Anomalous Rules: Anomalies can appear in the shop; start with the Fractalize Anomaly.
func on_run_start(run) -> void:
	run.params["anomaly_weight"] = 1
	run.consumables.append({"id": "fractalize", "kind": "anomaly"})
