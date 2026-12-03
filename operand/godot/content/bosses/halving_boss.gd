extends "res://core/effect.gd"

# Same rounding as the reference: Mult rounds half up with a floor of 1.
func modify_base(_ctx: Dictionary, t: Dictionary) -> void:
	t["chips"] = int(floor(t["chips"] * 0.5 + 0.5))
	t["mult"] = max(int(floor(t["mult"] * 0.5 + 0.5)), 1)
