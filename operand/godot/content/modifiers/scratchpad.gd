extends "res://core/effect.gd"
## Scratchpad: +1 Rewrite per round.

func modify_rules(rules: Dictionary) -> void:
	rules["rewrites"] += 1
