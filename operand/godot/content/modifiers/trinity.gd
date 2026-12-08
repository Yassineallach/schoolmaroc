extends "res://core/effect.gd"
## Trinity: ×3 Mult if the line contains Primes.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 3.0} if ctx["contains"].has("prime_set") else {}
