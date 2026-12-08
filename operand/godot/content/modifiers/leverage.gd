extends "res://core/effect.gd"
## Leverage: +250 Chips on every line; −2 Rewrites per round.

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	return {"chips": 250}


func modify_rules(rules: Dictionary) -> void:
	rules["rewrites"] = maxi(0, rules["rewrites"] - 2)
