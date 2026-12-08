extends "res://core/effect.gd"
## Practitioner: +1 Mult per Tool used this run.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"mult": int(ctx["run"]["tools_used"])} if int(ctx["run"].get("tools_used", 0)) > 0 else {}
