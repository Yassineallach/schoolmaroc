extends "res://core/effect.gd"
## Toolkit Rules: start with the Extra Memory Theorem and two Recall Tools.
func on_run_start(run) -> void:
	run.theorems.append("extra_memory")
	run._apply_theorem("extra_memory")
	for i in 2:
		run.consumables.append({"id": "recall", "kind": "tool"})
