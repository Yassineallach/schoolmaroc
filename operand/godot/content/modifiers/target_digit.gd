extends "res://core/effect.gd"
## Target Digit: each scored [digit] gives ×1.75 Mult; the digit changes each Challenge.

func _digit() -> int:
	return int(state.get("digit", 7))


func on_blind_start(ctx: Dictionary) -> void:
	state["digit"] = ctx["run"].rng.pick("relic_target", ctx["run"].allowed_digits)


func on_tile_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 1.75} if ctx["tile"] == _digit() else {}


func effect_text() -> String:
	return "Each scored %d gives ×1.75 Mult; the digit changes each Challenge." % _digit()
