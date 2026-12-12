extends "res://core/effect.gd"
## Breadth: +2 Rewrites, −1 Play per round; each unused Rewrite pays $1 at the end of a Challenge.

func modify_rules(rules: Dictionary) -> void:
	rules["rewrites"] += 2
	rules["plays"] = maxi(1, rules["plays"] - 1)
func on_round_end(ctx: Dictionary) -> Dictionary:
	var n: int = int(ctx["run"].rewrites_left)
	return {"dollars": n} if n > 0 else {}
