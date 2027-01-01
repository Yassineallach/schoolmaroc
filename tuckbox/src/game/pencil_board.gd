class_name PencilBoard
extends BoardView
## A sketch: lead outlines that are never quite straight, and a little crayon.

const PAPER := Color("f3ecdc")
const LEAD := Color("3d3a42")


## The same line always wavers the same way, so nothing trembles from one frame to the next.
func _stroke(a: Vector2, b: Vector2, wide: float, quirk: int) -> void:
	var off := (b - a).orthogonal().normalized() * minf(a.distance_to(b) * 0.025, 4.0)
	var points := PackedVector2Array()
	for i in 5:
		points.push_back(a.lerp(b, i / 4.0) + off * sin(quirk * 2.4 + i * 1.9))
	draw_polyline(points, LEAD, wide, true)


func _outline(rect: Rect2, wide: float, quirk: int) -> void:
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in 4:
		_stroke(corners[i], corners[(i + 1) % 4], wide, quirk + i)


func _crayon(color: Color, much := 0.5) -> Color:
	return PAPER.lerp(color, much)


func _outside_color() -> Color:
	return PAPER


func _shine() -> Color:
	return LEAD


func _glow() -> Color:
	return PAPER


func _shade() -> Color:
	return PAPER


func _draw_offcuts() -> void:
	pass


func _draw_floor(room: Puzzle.Room, _light: Color, origin: Vector2, cell: float, tray: bool) -> void:
	var tint := _crayon(Palette.paint(scheme, room.name), 0.1)
	for y in room.size:
		for x in room.size:
			if room.is_wall(x, y) and tray:
				continue
			draw_rect(Rect2(origin + Vector2(x, y) * cell, Vector2(cell, cell)).grow(0.6), tint if (x + y) % 2 == 0 else tint.darkened(0.045))


func _draw_walls(room: Puzzle.Room, color: Color, origin: Vector2, cell: float, tray: bool) -> void:
	var wide := room.size + 2
	var solid := _solid_cells(room, tray)
	var thick := maxf(1.0, cell * 0.035)
	for y in room.size:
		for x in room.size:
			var i := (y + 1) * wide + x + 1
			if not solid[i]:
				continue
			var at := origin + Vector2(x, y) * cell
			draw_rect(Rect2(at, Vector2(cell, cell)).grow(0.6), _crayon(color, 0.42))
			if cell < 7.0:
				continue
			for f: float in [0.33, 0.67, 1.0]:  # hatching, that runs on from cell to cell
				draw_line(at + Vector2(0, f) * cell, at + Vector2(f, 0) * cell, _crayon(color.darkened(0.25), 0.9), thick, true)
				if f < 1.0:
					draw_line(at + Vector2(f, 1) * cell, at + Vector2(1, f) * cell, _crayon(color.darkened(0.25), 0.9), thick, true)
	if cell < 7.0:
		return
	for y in room.size:
		for x in room.size:
			var i := (y + 1) * wide + x + 1
			if not solid[i]:
				continue
			var at := origin + Vector2(x, y) * cell
			var quirk := x * 7 + y * 13
			if not solid[i - wide]: _stroke(at, at + Vector2(cell, 0), thick, quirk)
			if not solid[i + wide]: _stroke(at + Vector2(0, cell), at + Vector2(cell, cell), thick, quirk + 1)
			if not solid[i - 1]: _stroke(at, at + Vector2(0, cell), thick, quirk + 2)
			if not solid[i + 1]: _stroke(at + Vector2(cell, 0), at + Vector2(cell, cell), thick, quirk + 3)


func _solid(rect: Rect2, color: Color) -> void:
	var s := rect.size.x
	draw_rect(rect.grow(-s * 0.05), _crayon(color, 0.72))
	_outline(rect.grow(-s * 0.05), maxf(1.0, s * 0.035), 3)
	if s > 26.0:  # gone over twice
		_outline(rect.grow(-s * 0.075), maxf(1.0, s * 0.02), 8)


func _draw_wall_block(_b: int, rect: Rect2, color: Color) -> void:
	_solid(rect, color)


func _draw_planks(rect: Rect2, _line: Color) -> void:
	var s := rect.size.x
	if s < 10.0 or not shapes:
		return
	for f: float in [0.36, 0.65]:
		_stroke(rect.position + Vector2(0.06, f) * s, rect.position + Vector2(0.94, f) * s, maxf(1.0, s * 0.03), int(f * 20.0))


func _draw_face(rect: Rect2) -> void:
	var s := rect.size.x
	var c := rect.position + Vector2(s * 0.5, s * 0.44) + _gaze() * s * 0.07
	for side: float in [-1.0, 1.0]:
		var eye := c + Vector2(s * 0.16 * side, 0)
		if _blink > 0.0 and not preview:
			draw_line(eye - Vector2(s * 0.05, 0), eye + Vector2(s * 0.05, 0), LEAD, s * 0.04, true)
		else:
			draw_circle(eye, s * 0.065, LEAD, true, -1.0, true)
	if s > 18.0:
		if _happy > 0.0:
			draw_arc(c + Vector2(0, s * 0.12), s * 0.14, 0.15, PI - 0.15, 14, LEAD, s * 0.045, true)
		else:
			_stroke(c + Vector2(-s * 0.08, s * 0.22), c + Vector2(s * 0.08, s * 0.22), s * 0.04, 2)


func _draw_rim(rect: Rect2, _color: Color) -> void:
	_outline(rect, maxf(1.0, minf(rect.size.x, 200.0) * 0.03), 5)


func _draw_lip(rect: Rect2, color: Color) -> void:
	_draw_rim(rect, color)


func _draw_goal(goal: Puzzle.Goal, at: Vector2, cell: float, _ground: Color) -> void:
	if cell < 4.0:
		return
	var rect := Rect2(at, Vector2(cell, cell)).grow(-cell * 0.14)
	var wide := maxf(1.0, cell * 0.03)
	for i in 4:  # broken lines: nothing is there yet
		var a: Vector2 = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)][i]
		var b: Vector2 = [Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y), rect.position][i]
		for part: float in [0.0, 0.4, 0.8]:
			draw_line(a.lerp(b, part), a.lerp(b, minf(part + 0.24, 1.0)), LEAD, wide, true)
	if goal.type == "@" and cell >= 12.0:
		for side: float in [-1.0, 1.0]:
			draw_circle(at + Vector2(0.5 + 0.13 * side, 0.44) * cell, cell * 0.045, LEAD, true, -1.0, true)
		_stroke(at + Vector2(0.42, 0.64) * cell, at + Vector2(0.58, 0.64) * cell, wide, 1)


func _draw_covered(at: Vector2, cell: float, out: float) -> void:
	if cell >= 8.0 and _seen_from_outside(cell):
		_outline(Rect2(at, Vector2(cell, cell)).grow(cell * 0.01 + out), maxf(1.0, cell * 0.06), 11)
