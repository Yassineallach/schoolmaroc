extends "res://core/effect.gd"
## Cross Product: ×1.25 Mult per junction cell in the line (a digit locked in by a crossing line).

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var n: int = int(ctx["run"].get("junctions", 0))
	return {"x_mult": pow(1.25, n)} if n > 0 else {}
