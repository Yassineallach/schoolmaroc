extends "res://core/effect.gd"
## Eight Held: +13 Mult per pending 8 outside the line.

func on_held(ctx: Dictionary) -> Dictionary:
	return {"mult": 13} if ctx["tile"] == 8 else {}
