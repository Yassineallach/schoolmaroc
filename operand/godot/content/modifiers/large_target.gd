extends "res://core/effect.gd"
## Large Target: +1 Chip per point of the line's target (at most +200).

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var t: int = mini(200, absi(int(ctx["run"].get("target", 0))))
	return {"chips": t} if t > 0 else {}
