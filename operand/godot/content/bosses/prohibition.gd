extends "res://core/effect.gd"

func modify_rules(r: Dictionary) -> void:
	r["banned_ops"].append("*")
