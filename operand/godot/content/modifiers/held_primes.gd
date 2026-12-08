extends "res://core/effect.gd"
## Held Primes: each pending prime outside the line, 1 in 2 chance of $1.

func on_held(ctx: Dictionary) -> Dictionary:
	return {"dollars": 1} if ctx["tile"] in [2, 3, 5, 7] and ctx["rng"] != null and ctx["rng"].chance("held_primes", 2) else {}
