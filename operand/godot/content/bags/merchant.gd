extends "res://core/effect.gd"
## Merchant Rules: start with Tool Supply, Star Catalog and the Pigeonhole Principle.
func on_run_start(run) -> void:
	for id in ["tool_supply", "star_catalog", "pigeonhole"]:
		run.theorems.append(id)
		run._apply_theorem(id)
