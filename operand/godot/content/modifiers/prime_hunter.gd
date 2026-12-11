extends "res://core/effect.gd"
## Prime Hunter: ×2.5 Mult if every cell holds a prime.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 2.5} if ctx["digits"].all(func(d): return is_prime(d, ctx)) else {}
