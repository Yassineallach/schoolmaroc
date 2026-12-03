extends "res://core/effect.gd"
## Composite Rules: no primes; only 1, 4, 6, 8 and 9 can be written.
func on_run_start(run) -> void:
	run.allowed_digits = [1, 4, 6, 8, 9]
