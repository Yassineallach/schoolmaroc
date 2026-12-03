extends "res://core/effect.gd"
## Purist Rules: lines that use a single operator type score ×2 Mult.

func final_step(ctx: Dictionary, t: Dictionary) -> void:
	if ctx["form"] in ["sum", "product", "difference", "quotient"]:
		t["mult"] *= 2
