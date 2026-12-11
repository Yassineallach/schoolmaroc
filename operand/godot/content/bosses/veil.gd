extends "res://core/effect.gd"
## The Veil: 1 in 7 targets stay hidden until their line is full.

func on_blind_start(ctx: Dictionary) -> void:
	var run = ctx["run"]
	var hid := []
	for li in run.open_lines():
		if run.rng.chance("boss", 7):
			hid.append(li)
	run.boss_state["hidden"] = hid
