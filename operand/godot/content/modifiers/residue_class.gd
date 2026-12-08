extends "res://core/effect.gd"
## Residue Class: gains +3 Chips per Rewrite whose new target ≡ k (mod 3); k changes each Challenge.

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	var c: int = int(state.get("chips", 0))
	return {"chips": c} if c > 0 else {}


func on_blind_start(ctx: Dictionary) -> void:
	state["k"] = ctx["run"].rng.randi_in("relic_target", 0, 2)


func on_rewrite(ctx: Dictionary) -> Dictionary:
	if int(ctx.get("target", -1)) % 3 == int(state.get("k", 0)):
		state["chips"] = int(state.get("chips", 0)) + 3
	return {}


func effect_text() -> String:
	return "Gains +3 Chips per Rewrite whose new target leaves remainder %d after dividing by 3 (now +%d)." % [int(state.get("k", 0)), int(state.get("chips", 0))]
