extends "res://core/effect.gd"
## Recurrence Relation: ×2 Mult if this Pattern was already played this round.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 2.0} if ctx["run"].get("round_patterns", []).has(ctx["pattern"]) else {}
