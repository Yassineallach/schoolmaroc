extends "res://core/effect.gd"
## Absorption: when a Challenge starts, destroys the Relic to its right (not a Constant one) and
## gains Mult equal to twice its sell value.

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	var m: int = int(state.get("mult", 0))
	return {"mult": m} if m > 0 else {}


func on_blind_start(ctx: Dictionary) -> void:
	var run = ctx["run"]
	var i: int = run.modifiers.find(self)
	if i < 0 or i + 1 >= run.modifiers.size():
		return
	var right = run.modifiers[i + 1]
	if run.is_constant(right):
		return
	state["mult"] = int(state.get("mult", 0)) + 2 * run.sell_value(right)
	run.modifiers.remove_at(i + 1)
