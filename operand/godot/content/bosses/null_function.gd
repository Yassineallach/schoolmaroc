extends "res://core/effect.gd"
## The Null Function (Showdown): one random Relic is switched off, a new one after each Play.

func on_blind_start(ctx: Dictionary) -> void:
	ctx["run"]._switch_relic()


func on_play(_ctx: Dictionary) -> Dictionary:
	return {"switch_relic": true}
