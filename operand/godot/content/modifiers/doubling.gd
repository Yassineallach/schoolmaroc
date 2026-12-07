extends "res://core/effect.gd"
## Doubling: sell it to take a Double Lemma (the next Lemma taken comes twice).
const Lemmas = preload("res://core/lemmas.gd")

func on_sell(ctx: Dictionary) -> Dictionary:
	var run = ctx["run"]
	run.lemma_events += Lemmas.add(run, {"id": "double_l"})
	return {}
