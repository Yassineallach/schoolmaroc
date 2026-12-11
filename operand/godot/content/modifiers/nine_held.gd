extends "res://core/effect.gd"
## Nine Held: each pending 9 outside the line gives ×2 Mult.

func on_held(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 2.0} if ctx["tile"] == 9 else {}
