extends "res://core/effect.gd"
## Floor Function: ÷ need not divide exactly; the result rounds down (Run passes this to
## Grid.check). A line that used a rounded ÷ scores ×0.8 Mult.

func on_line_scored(ctx: Dictionary) -> Dictionary:
	return {"x_mult": 0.8} if ctx["run"].get("rounded", false) else {}
