extends "res://core/effect.gd"
## Retrospect: ×(1 + 0.25 per Challenge skipped this run) Mult on every scored line.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var skips: int = int(ctx["run"].get("skips", 0))
	return {"x_mult": 1.0 + 0.25 * skips} if skips > 0 else {}
