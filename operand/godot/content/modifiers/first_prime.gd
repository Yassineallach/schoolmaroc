extends "res://core/effect.gd"
## First Prime: the first scored prime digit of the line gives ×2 Mult (each time it scores).

func on_tile_scored(ctx: Dictionary) -> Dictionary:
	var first := -1
	for i in ctx["tiles"].size():
		if int(ctx["tiles"][i]["value"]) in [2, 3, 5, 7]:
			first = i
			break
	return {"x_mult": 2.0} if first >= 0 and ctx["tile_index"] == first else {}
