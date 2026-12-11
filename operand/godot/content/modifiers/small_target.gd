extends "res://core/effect.gd"
## Small Target: ×1.5 Mult if the target is 10 or less.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var r: Dictionary = ctx["run"]
	return {"x_mult": 1.5} if r.has("target") and int(r["target"]) <= 10 and int(r["target"]) != 0 else {}
