extends "res://core/effect.gd"
## Exact Change: earn $1 per junction cell in the line.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var n: int = int(ctx["run"].get("junctions", 0))
	return {"dollars": n} if n > 0 else {}
