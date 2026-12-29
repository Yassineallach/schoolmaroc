class_name EndingBoard
extends BoardView
## The nest of boxes of the ending, in the colours of the worlds: the last lesson's inside,
## the first world's outside, and in between the ones on the way back.

func _room_color(r: int) -> Color:
	var out := puzzle.rooms.size() - 1
	return Catalog.color(roundi(float(r) / out * Catalog.last_lesson().x))


func _box_color(b: int) -> Color:
	if puzzle.boxes[b].kind == Puzzle.Kind.CRATE:
		return Catalog.color(b - puzzle.rooms.size())  # the player and the boxes come first
	return super(b)
