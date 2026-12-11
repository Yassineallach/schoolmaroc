extends "res://core/effect.gd"
## The Inverter: Form bonuses swap: All Plus with All Divide, All Times with All Minus.

func swap_form(form: String) -> String:
	return {"sum": "quotient", "quotient": "sum", "product": "difference", "difference": "product"}.get(form, form)
