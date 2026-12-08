extends "res://core/effect.gd"
## Abstention: gains +3 Mult whenever a Pack is skipped.

func on_line_scored(_ctx: Dictionary) -> Dictionary:
	var m: int = int(state.get("mult", 0))
	return {"mult": m} if m > 0 else {}


func on_pack_skip(_ctx: Dictionary) -> void:
	state["mult"] = int(state.get("mult", 0)) + 3
