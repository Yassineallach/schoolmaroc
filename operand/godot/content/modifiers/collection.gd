extends "res://core/effect.gd"
## Collection: ×1.5 Mult for each Uncommon Relic owned.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var n: int = ctx["run"].get("relics", []).filter(func(r): return r["rarity"] == "uncommon").size()
	return {"x_mult": pow(1.5, n)} if n > 0 else {}
