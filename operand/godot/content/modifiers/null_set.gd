extends "res://core/effect.gd"
## Null Set: ×1 Mult per empty Relic slot; it counts itself as empty; at least ×1.5.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var relics: Array = ctx["run"].get("relics", [])
	if relics.is_empty():
		return {}
	var used: int = relics.filter(func(r): return not r["inverse"]).size()
	var x: float = maxf(1.5, float(int(ctx["run"]["mod_slots"]) - used + 1))
	return {"x_mult": x}
