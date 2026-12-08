extends "res://core/effect.gd"
## Exchange: if the round's first Rewrite is on a 2-cell line, earn $3.

func on_rewrite(ctx: Dictionary) -> Dictionary:
	return {"dollars": 3} if ctx.get("first", false) and ctx.get("cells", []).size() == 2 else {}
