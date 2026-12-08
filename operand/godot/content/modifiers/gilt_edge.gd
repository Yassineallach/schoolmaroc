extends "res://core/effect.gd"
## Gilt Edge: scored Gilded cells give $4.

func on_tile_scored(ctx: Dictionary) -> Dictionary:
	return {"dollars": 4} if ctx["tile_data"].get("coating", "") == "gilded" else {}
