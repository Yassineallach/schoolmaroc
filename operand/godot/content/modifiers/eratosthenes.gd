extends "res://core/effect.gd"
## Eratosthenes (Legendary): gains ×1 Mult each time an item erases a prime digit (2, 3, 5, 7).
## Only items count (Erase, Anomalies), never the player's own ⌫ or unsubmitted digits.

func on_digits_erased(ctx: Dictionary) -> void:
	if ctx["by"] != "item":
		return
	var primes: int = ctx["digits"].filter(func(d): return int(d) in [2, 3, 5, 7]).size()
	state["x"] = float(state.get("x", 1.0)) + primes


func on_line_scored(_ctx: Dictionary) -> Dictionary:
	var x: float = float(state.get("x", 1.0))
	return {"x_mult": x} if x > 1.0 else {}
