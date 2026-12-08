extends "res://core/effect.gd"
## Ancient Operator: ×1.5 Mult per [operator] in the line; the operator changes each Challenge.

func _op() -> String:
	return str(state.get("op", "+"))


func on_blind_start(ctx: Dictionary) -> void:
	state["op"] = ctx["run"].rng.pick("relic_target", ["+", "-", "*", "/"])


func on_line_scored(ctx: Dictionary) -> Dictionary:
	var n: int = op_count(ctx, _op())
	return {"x_mult": pow(1.5, n)} if n > 0 else {}


func effect_text() -> String:
	return "×1.5 Mult per %s in the line; the operator changes each Challenge." % {"+": "+", "-": "−", "*": "×", "/": "÷"}[_op()]
