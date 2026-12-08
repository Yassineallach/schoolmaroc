extends "res://core/effect.gd"
## Monotone Run: ×2 Mult if the digits rise or fall in cell order.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var d: Array = ctx["digits"]
	if d.size() < 2:
		return {}
	var up := true
	var down := true
	for i in range(1, d.size()):
		up = up and d[i] > d[i - 1]
		down = down and d[i] < d[i - 1]
	return {"x_mult": 2.0} if up or down else {}
