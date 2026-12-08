extends "res://core/effect.gd"
## Mixed Pair: ×2 Mult if the line uses ÷ and at least one other operator.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var ops: Array = ctx["ops"]
	return {"x_mult": 2.0} if ops.has("/") and ops.any(func(o): return o != "/") else {}
