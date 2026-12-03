extends "res://core/effect.gd"

func final_step(ctx: Dictionary, t: Dictionary) -> void:
	if ctx["form"] == "quotient":
		t["mult"] *= 2
	elif ctx["ops"].has("+"):
		t["mult"] *= 0.5
