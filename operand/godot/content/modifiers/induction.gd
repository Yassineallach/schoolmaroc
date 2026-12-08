extends "res://core/effect.gd"
## Induction: +100 Chips if the line scores as a Run (Sequence).

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"chips": 100} if ctx["pattern"] == "sequence" else {}
