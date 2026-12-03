extends "res://core/effect.gd"

func on_play(ctx: Dictionary) -> Dictionary:
	return {"dollars": -int(ctx["run"]["placed_from_hand"])}
