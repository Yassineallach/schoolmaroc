extends "res://core/effect.gd"
## Replicator: if the round's first line needed exactly one written digit, an Echo Mark cell
## joins your cells (placed now and on every new grid).

func on_line_played(ctx: Dictionary) -> void:
	var run = ctx["run"]
	if ctx["first"] and int(ctx["entered"]) == 1:
		run.cell_specials.append({"mark": "echo_m"})
		run._place_cell_special({"mark": "echo_m"})
