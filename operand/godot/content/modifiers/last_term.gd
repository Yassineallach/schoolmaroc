extends "res://core/effect.gd"
## Last Term: ×3 Mult on the final Play of the round.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 3.0} if int(ctx["run"].get("plays_left", 0)) == 1 else {}
