extends "res://core/effect.gd"
## Variance: gains ×0.2 Mult per line in a row that is not your most-played Pattern; resets otherwise.

func _most(ctx: Dictionary) -> String:
	var best := ""
	var n := 0
	var played: Dictionary = ctx["run"].get("played", {})
	for k in played:
		if str(k).begins_with("played_") and int(played[k]) > n:
			n = int(played[k])
			best = str(k).trim_prefix("played_")
	return best


func on_line_scored(ctx: Dictionary) -> Dictionary:
	if ctx["pattern"] == _most(ctx):
		return {}
	var x: float = float(state.get("x", 1.0)) + 0.2
	return {"x_mult": x}


func after_line(ctx: Dictionary) -> void:
	state["x"] = 1.0 if ctx["pattern"] == _most(ctx) else float(state.get("x", 1.0)) + 0.2
