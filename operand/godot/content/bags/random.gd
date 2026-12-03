extends "res://core/effect.gd"
## Random Rules: every Challenge allows 6 random digits (stream "bag").
func on_blind_start(ctx: Dictionary) -> void:
	if not ctx.has("rules"):
		return
	var pool: Array = ctx["run"].allowed_digits.duplicate()
	var keep := []
	for i in 6:
		var d: int = ctx["run"].rng.pick("bag", pool)
		pool.erase(d)
		keep.append(d)
	keep.sort()
	ctx["rules"]["digits"] = keep
