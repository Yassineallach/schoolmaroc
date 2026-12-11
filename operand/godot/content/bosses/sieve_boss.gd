extends "res://core/effect.gd"
## The Sieve: prime cells score nothing (no Chips, no coating, no Relic effects).

func debuff_tile(ctx: Dictionary) -> bool:
	return is_prime(ctx["tile"], ctx)
