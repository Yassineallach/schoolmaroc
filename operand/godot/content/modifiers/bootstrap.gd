extends "res://core/effect.gd"
## Bootstrap: +2 Mult per $5 held.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 2 * (int(ctx["run"]["money"]) / 5)} if int(ctx["run"].get("money", 0)) >= 5 else {}
