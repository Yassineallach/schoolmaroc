extends "res://core/effect.gd"
## Valuation: +Mult equal to the total sell value of the other Relics.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var total := 0
	var skipped_self := false
	for r in ctx["run"].get("relics", []):
		if r["id"] == id and not skipped_self:
			skipped_self = true
			continue
		total += int(r["sell"])
	return {"mult": total} if total > 0 else {}
