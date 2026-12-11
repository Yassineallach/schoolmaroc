extends "res://core/effect.gd"
## The Permutation (Showdown): when the Challenge starts, the Relics are shuffled and shown
## face down until it ends.

func on_blind_start(ctx: Dictionary) -> void:
	var run = ctx["run"]
	run.rng.shuffle("boss", run.modifiers)
	run.boss_state["face_down"] = true
