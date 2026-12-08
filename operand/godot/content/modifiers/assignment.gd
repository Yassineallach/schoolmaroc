extends "res://core/effect.gd"
## Assignment: earn $4 when playing the listed Pattern; it changes each Challenge.

func _pattern() -> String:
	return str(state.get("pattern", "parity"))


func on_blind_start(ctx: Dictionary) -> void:
	var pats: Array = ctx["run"].catalog["patterns"].map(func(p): return p["id"]).filter(func(p): return p != "scatter")
	state["pattern"] = ctx["run"].rng.pick("relic_target", pats)


func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"dollars": 4} if ctx["pattern"] == _pattern() else {}


func effect_text() -> String:
	return "Earn $4 when the line scores as %s; it changes each Challenge." % {"parity": "Evens or Odds", "sequence": "a Run", "progression": "a Step", "prime_set": "Primes", "geometric": "a Ratio"}.get(_pattern(), _pattern())
