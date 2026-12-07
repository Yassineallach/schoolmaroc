extends "res://core/effect.gd"
## Stereo Rules: a Double Lemma after each Boss is beaten.
const Lemmas = preload("res://core/lemmas.gd")

func on_boss_defeated(run) -> void:
	run.lemma_events += Lemmas.add(run, {"id": "double_l"})
	run.lemma_events.append({"id": "double_l", "text": "Stereo Rules"})
