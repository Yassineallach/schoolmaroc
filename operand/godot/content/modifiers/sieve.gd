extends "res://core/effect.gd"
## Sieve: earn $5 when you Rewrite a line holding 3 or more written primes.

func on_rewrite(ctx: Dictionary) -> Dictionary:
	var n: int = ctx.get("written", []).filter(func(d): return is_prime(int(d), {"run": {"all_prime": ctx["run"].has_relic("pseudoprime")}})).size()
	return {"dollars": 5} if n >= 3 else {}
