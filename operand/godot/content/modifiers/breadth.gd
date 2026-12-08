extends "res://core/effect.gd"
## Breadth: +2 Rewrites, −1 Play per round.

func modify_rules(rules: Dictionary) -> void:
	rules["rewrites"] += 2
	rules["plays"] = maxi(1, rules["plays"] - 1)
