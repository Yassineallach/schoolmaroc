extends "res://core/effect.gd"
## Trade-Off: when a Challenge starts, +3 Plays and no Rewrites at all.

func modify_rules(rules: Dictionary) -> void:
	rules["plays"] += 3
	rules["no_rewrites"] = true
