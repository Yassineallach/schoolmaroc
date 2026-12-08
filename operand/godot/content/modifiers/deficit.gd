extends "res://core/effect.gd"
## Deficit: +4 Mult per digit your Rule Variant forbids.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": 4 * int(ctx["run"]["forbidden"])} if int(ctx["run"].get("forbidden", 0)) > 0 else {}
