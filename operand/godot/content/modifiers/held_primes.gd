extends "res://core/effect.gd"
## Held Primes: each pending prime outside the line, 1 in 2 chance of $1.

func on_held(ctx: Dictionary) -> Dictionary:
	return {"dollars": 1} if is_prime(ctx["tile"], ctx) and ctx["rng"] != null and ctx["rng"].chance("held_primes", 2, float(ctx["run"].get("prob", 1.0))) else {}
