extends "res://core/effect.gd"
## The Fixed Point (Showdown): one cell is pinned and every Play must include it; after each
## Play the pin moves to another empty cell.

func on_blind_start(ctx: Dictionary) -> void:
	ctx["run"]._move_pin()


func on_play(_ctx: Dictionary) -> Dictionary:
	return {"move_pin": true}
