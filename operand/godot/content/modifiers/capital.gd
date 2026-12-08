extends "res://core/effect.gd"
## Capital: +2 Chips per $1 held.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 2 * int(ctx["run"]["money"])} if int(ctx["run"].get("money", 0)) > 0 else {}
