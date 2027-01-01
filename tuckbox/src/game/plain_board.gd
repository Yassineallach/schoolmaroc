class_name PlainBoard
extends BoardView
## Flat squares, the way a game looks before anyone has painted it.

const PAINTS := {"O": "8d949c", "A": "4a86e8", "B": "3fa34d", "C": "b05cc4", "D": "d9822b", "crate": "f1c232", "player": "e64545"}
const LINE := Color("111111")


func _paint(part: String) -> Color:
	return Color(PAINTS[part] as String) if PAINTS.has(part) else Palette.paint(scheme, part)


func _room_color(r: int) -> Color:
	return _paint(puzzle.rooms[r].name)


func _box_color(b: int) -> Color:
	match puzzle.boxes[b].kind:
		Puzzle.Kind.PLAYER: return _paint("player")
		Puzzle.Kind.CRATE: return _paint("crate")
	return super(b)


func _outside_color() -> Color:
	return LINE


func _paints() -> Array[Color]:
	return [_paint("player"), _paint("crate"), _paint("A"), _paint("B")]


func _draw_offcuts() -> void:
	pass


func _draw_floor(room: Puzzle.Room, light: Color, origin: Vector2, cell: float, tray: bool) -> void:
	for y in room.size:
		for x in room.size:
			if room.is_wall(x, y) and tray:
				continue
			var rect := Rect2(origin + Vector2(x, y) * cell, Vector2(cell, cell))
			draw_rect(rect, light)
			if cell > 8.0:
				draw_rect(rect, light.darkened(0.45), false, 1.0)


func _draw_walls(room: Puzzle.Room, color: Color, origin: Vector2, cell: float, tray: bool) -> void:
	var solid := _solid_cells(room, tray)
	for y in room.size:
		for x in room.size:
			if solid[(y + 1) * (room.size + 2) + x + 1]:
				draw_rect(Rect2(origin + Vector2(x, y) * cell, Vector2(cell, cell)).grow(0.6), color)


func _solid(rect: Rect2, color: Color) -> void:
	draw_rect(rect, color)
	draw_rect(rect, LINE, false, maxf(1.0, rect.size.x * 0.03))


func _draw_wall_block(_b: int, rect: Rect2, color: Color) -> void:
	_solid(rect, color)


func _draw_planks(_rect: Rect2, _line: Color) -> void:
	pass


func _draw_face(rect: Rect2) -> void:
	var s := rect.size.x
	for side: float in [-1.0, 1.0]:
		var tall := 0.06 if _happy > 0.0 or _blink > 0.0 and not preview else 0.2
		draw_rect(Rect2(rect.position + (Vector2(0.5 + side * 0.17 - 0.06, 0.5 - tall * 0.5) + _gaze() * 0.07) * s, Vector2(0.12, tall) * s), LINE)


func _draw_rim(rect: Rect2, _color: Color) -> void:
	draw_rect(rect, LINE, false, maxf(1.0, minf(rect.size.x, 200.0) * 0.025))


func _draw_goal(goal: Puzzle.Goal, at: Vector2, cell: float, _ground: Color) -> void:
	if cell < 4.0:
		return
	var color := _paint("player") if goal.type == "@" else Color.WHITE
	draw_rect(Rect2(at, Vector2(cell, cell)).grow(-cell * 0.16), color, false, maxf(1.0, cell * 0.06))
	if goal.type == "@" and cell >= 12.0:
		for side: float in [-1.0, 1.0]:
			draw_rect(Rect2(at + Vector2(0.5 + side * 0.13 - 0.04, 0.42) * cell, Vector2(0.08, 0.16) * cell), color)


func _draw_covered(at: Vector2, cell: float, out: float) -> void:
	if _seen_from_outside(cell):
		draw_rect(Rect2(at, Vector2(cell, cell)).grow(out), Color.WHITE, false, maxf(1.0, cell * 0.05))
