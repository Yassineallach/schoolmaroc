extends "res://core/effect.gd"
## Rebate: earn $5 per Rewrite of a line holding a written [digit]; the digit changes each Challenge.

func _digit() -> int:
	return int(state.get("digit", 5))


func on_blind_start(ctx: Dictionary) -> void:
	state["digit"] = ctx["run"].rng.pick("relic_target", ctx["run"].allowed_digits)


func on_rewrite(ctx: Dictionary) -> Dictionary:
	return {"dollars": 5} if ctx.get("written", []).has(_digit()) else {}


func effect_text() -> String:
	return "Earn $5 per Rewrite of a line holding a written %d; the digit changes each Challenge." % _digit()
