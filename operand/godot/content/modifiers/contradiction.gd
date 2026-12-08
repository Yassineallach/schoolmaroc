extends "res://core/effect.gd"
## Contradiction: the round's first Rewrite levels up the Pattern of the digits written in that line.

func on_rewrite(ctx: Dictionary) -> Dictionary:
	var run = ctx["run"]
	var w: Array = ctx.get("written", [])
	if not ctx.get("first", false) or w.is_empty():
		return {}
	var key: String = "pattern:" + str(run.scoring.hands.detect_pattern(w)["pattern"])
	run.levels[key] = run.levels.get(key, 1) + 1
	return {}
