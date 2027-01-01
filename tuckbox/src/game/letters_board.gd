class_name LettersBoard
extends BoardView
## The puzzles the way they are written down in levels/*.txt: one letter to a cell.

const SIZES: Array[int] = [16, 32, 64, 128]  # letters are drawn at these and scaled, or zooming would fill the memory with sizes
const SMALLEST := 8.0  # a cell smaller than this is only a speck

var _under := Color.BLACK  # the floor below the box being drawn


func _letter(c: String, at: Vector2, cell: float, color: Color) -> void:
	if cell < SMALLEST:
		draw_rect(Rect2(at + Vector2.ONE * cell * 0.35, Vector2.ONE * cell * 0.3), color)
		return
	var wanted := cell * 0.86
	var font_size := SIZES[-1]
	for s in SIZES:
		if s >= wanted:
			font_size = s
			break
	var k := wanted / font_size
	var wide := Kit.DISPLAY.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_set_transform_matrix(_bend * Transform2D(0.0, Vector2.ONE * k, 0.0, at + Vector2.ONE * cell * 0.5))
	draw_string(Kit.DISPLAY, Vector2(-wide * 0.5, font_size * (0.55 if c == "*" else 0.34)), c, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	draw_set_transform_matrix(_bend)


func _outside_color() -> Color:
	return Palette.deep(_room_color(0), 0.07)


func _draw_offcuts() -> void:
	pass


func _draw_floor(room: Puzzle.Room, light: Color, origin: Vector2, cell: float, tray: bool) -> void:
	var n := room.size
	var paper := light.darkened(0.35)
	for y in n:
		for x in n:
			var at := origin + Vector2(x, y) * cell
			if not tray or not room.is_wall(x, y):
				draw_rect(Rect2(at, Vector2(cell, cell)).grow(0.6), paper)
			if not room.is_wall(x, y) and cell >= SMALLEST:
				draw_circle(at + Vector2(0.5, 0.5) * cell, cell * 0.05, Color(Palette.BONE, 0.45))


func _draw_walls(room: Puzzle.Room, color: Color, origin: Vector2, cell: float, tray: bool) -> void:
	var solid := _solid_cells(room, tray)
	for y in room.size:
		for x in room.size:
			if solid[(y + 1) * (room.size + 2) + x + 1]:
				_letter("#", origin + Vector2(x, y) * cell, cell, color)


func _draw_goal(goal: Puzzle.Goal, at: Vector2, cell: float, ground: Color) -> void:
	draw_rect(Rect2(at, Vector2(cell, cell)), ground.darkened(0.35))
	_letter(goal.type, at, cell, Palette.paint(scheme, "player") if goal.type == "@" else Palette.BONE)


func _draw_box(b: int, at: Vector3, origin: Vector2, cell: float, depth: int, mirror: bool) -> void:
	_under = _floor_color(puzzle.pos[b].x).darkened(0.35) if puzzle.pos[b].x >= 0 else _outside_color()
	super(b, at, origin, cell, depth, mirror)


func _solid(rect: Rect2, _color: Color) -> void:
	draw_rect(rect, _under)


func _draw_planks(rect: Rect2, _line: Color) -> void:
	_letter("y", rect.position, rect.size.x, Palette.paint(scheme, "crate"))


func _draw_face(rect: Rect2) -> void:
	_letter("P" if _happy > 0.0 else "p", rect.position, rect.size.x, Palette.paint(scheme, "player").lightened(0.15))


func _draw_rim(rect: Rect2, color: Color) -> void:
	draw_rect(rect, color, false, maxf(1.0, rect.size.x * 0.02))


## Brackets close round what is in its place.
func _draw_covered(at: Vector2, cell: float, out: float) -> void:
	if not _seen_from_outside(cell):
		return
	_letter("[", at - Vector2(cell * 0.38 + out, 0), cell, Palette.BONE)
	_letter("]", at + Vector2(cell * 0.38 + out, 0), cell, Palette.BONE)
