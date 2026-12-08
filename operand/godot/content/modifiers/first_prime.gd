extends "res://core/effect.gd"
## First Prime: the first scored prime digit of the line gives ×2 Mult (each time it scores).

func on_tile_scored(ctx: Dictionary) -> Dictionary:
	var first := -1
	for i in ctx["tiles"].size():
		if is_prime(int(ctx["tiles"][i]["value"]), ctx):
			first = i
			break
	return {"x_mult": 2.0} if first >= 0 and ctx["tile_index"] == first else {}
