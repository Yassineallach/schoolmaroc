extends "res://core/effect.gd"
## Set Theory: +3 Mult for each Relic owned (itself included).

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 3 * ctx["run"]["relics"].size()} if not ctx["run"].get("relics", []).is_empty() else {}
