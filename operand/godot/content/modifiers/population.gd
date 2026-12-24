extends "res://core/effect.gd"
## Population: when a Challenge starts, create 2 Common Relics (if there is room).
const Registry = preload("res://content/registry.gd")

func on_blind_start(ctx: Dictionary) -> void:
	var run = ctx["run"]
	for k in 2:
		if not run.relic_room():
			return
		var owned: Array = run.modifiers.map(func(m): return m.id)
		var pool: Array = run.catalog["modifiers"].filter(func(e): return e["rarity"] == "common" and Registry.is_implemented("modifiers", e["id"]) and run.relic_allowed(e["id"]) and not owned.has(e["id"]) and not run.trial_rule("banned_relics", []).has(e["id"]))
		if pool.is_empty():
			return
		var m = Registry.make("modifiers", run.rng.pick("relic_spawn", pool))
		if run.trial_rule("all_constant", false):
			m.state["constant"] = true
		run.modifiers.append(m)
		run.relic_added(m)
