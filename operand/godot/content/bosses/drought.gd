extends "res://core/effect.gd"
## The Drought: no Rewrites this Challenge.
func modify_rules(r: Dictionary) -> void:
	r["rewrites"] = 0
