extends "res://core/effect.gd"
## Composite Rules: no odd primes; only 1, 2, 4, 6, 8 and 9 can be written.
func on_run_start(run) -> void:
	run.allowed_digits = [1, 2, 4, 6, 8, 9]
