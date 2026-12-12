extends "res://core/effect.gd"
## The Inverter: every pure Form scores as the next more common one: All Divide as All Minus,
## All Minus as All Times, All Times as All Plus, All Plus as Mixed.

func swap_form(form: String) -> String:
	return {"quotient": "difference", "difference": "product", "product": "sum", "sum": "mixed"}.get(form, form)
