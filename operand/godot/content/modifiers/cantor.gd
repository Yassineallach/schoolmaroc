extends "res://core/effect.gd"
## Cantor (Legendary): leaving the shop, an Inverse copy of a random Tool, Upgrade or Anomaly
## held is created (Inverse items take no slot).

func on_shop_leave(ctx: Dictionary) -> void:
	var run = ctx["run"]
	if run.consumables.is_empty():
		return
	var c: Dictionary = run.rng.pick("cantor", run.consumables)
	run.consumables.append({"id": c["id"], "kind": c["kind"], "finish": "inverse"})
