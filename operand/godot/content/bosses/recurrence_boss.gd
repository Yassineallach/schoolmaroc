extends "res://core/effect.gd"
## The Recurrence: after each submitted line, every pending digit is erased.

func on_play(_ctx: Dictionary) -> Dictionary:
	return {"erase_pending": true}
