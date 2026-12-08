extends "res://core/effect.gd"
## Draft Paper: +3 Rewrites per round, −1 Relic slot.

func modify_rules(rules: Dictionary) -> void:
	rules["rewrites"] += 3


func slot_delta() -> int:
	return -1
