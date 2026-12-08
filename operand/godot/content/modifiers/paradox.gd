extends "res://core/effect.gd"
## Paradox: ×3 Mult on every line; −1 Play each Challenge.

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	return {"x_mult": 3.0}


func modify_rules(rules: Dictionary) -> void:
	rules["plays"] = maxi(1, rules["plays"] - 1)
