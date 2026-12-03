extends "res://core/effect.gd"
## The Shackle: one random allowed digit cannot be written this Challenge.
func modify_rules(r: Dictionary) -> void:
	r["ban_random_digit"] = true
