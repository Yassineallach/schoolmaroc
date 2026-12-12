extends "res://core/effect.gd"
## Absorb Coating: gains ×0.05 Mult per coated cell scored (this line included), then strips the coatings.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	var n: int = ctx["tiles"].filter(func(t): return t.has("coating")).size()
	var x: float = float(state.get("x", 1.0)) + 0.05 * n
	return {"x_mult": x} if x > 1.0 else {}


func after_line(ctx: Dictionary) -> void:
	state["x"] = float(state.get("x", 1.0)) + 0.05 * ctx["tiles"].filter(func(t): return t.has("coating")).size()


func on_line_played(ctx: Dictionary) -> void:
	var run = ctx["run"]
	for c in ctx["cells"]:
		var sp: Dictionary = run.grid.specials.get(c, {})
		if sp.has("coating"):
			sp.erase("coating")
			if sp.is_empty():
				run.grid.specials.erase(c)
