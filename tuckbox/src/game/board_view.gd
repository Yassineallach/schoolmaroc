class_name BoardView
extends Control
## Draws a Puzzle: the room the player is in, what surrounds it, and the live
## interior of every box down to a few pixels. Also used for the small previews.

signal settled  ## the running animation has finished

const STEP_TIME := 0.12
const ROOM_TIME := 0.28
const JUMP_TIME := 0.55
const REWIND_TIME := 0.09
const MIN_ROOM_PX := 5.0
const MAX_DEPTH := 14
const MAX_CLIMB := 4  # each level is 5 to 7 times bigger, and floats run out
const CHIP_TIME := 0.8


## A splinter of paint left where a box has just been.
class Chip:
	var room: int
	var at: Vector2  # in the room's cells
	var drift: Vector2
	var side: float
	var color: Color
	var age := 0.0


## Fraction of a cell left visible around the room, so the outside stays in sight.
@export var margin_cells := 0.55
## Previews skip surroundings, blinking and the starry flash.
@export var preview := false
## The part of the view the current room is fitted into. The surroundings fill the rest.
var focus := Rect2()

var puzzle: Puzzle
var scheme := 0  # which of the palette's coats of paint
var shapes := true
var calm := false  # reduce motion
var pace := 1.0  # how much faster than usual things move
var pointed := -1  # a box to point out, for a hint

var _from := {}  # box -> Vector3 it is travelling from
var _was_in := 0  # room the player was in before the current move
var _climb_turned := false  # whether the last _climb or _frame_between went through a mirror
var _crops := {}
var _mirrors := {}  # room -> the same room seen in a mirror
var _dug := {}  # long room -> itself with passages through the padding
var _solids := {}  # room -> which of its cells are drawn as wall
var _busy_rooms := {}  # rooms that contain something moving
var _t := 1.0
var _duration := STEP_TIME
var _cam_from := Vector3.ZERO
var _flash := 0.0
var _flash_color := Palette.NIGHT
var _shake := 0.0
var _shake_dir := Vector2.ZERO
var _look := Vector2.ZERO
var _blink := 0.0
var _blink_wait := 3.0
var _happy := 0.0
var _chips: Array[Chip] = []
var _style := StyleBoxFlat.new()


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style.anti_aliasing_size = 0.75
	set_process(not preview)


func show_puzzle(p: Puzzle) -> void:
	puzzle = p
	scheme = Catalog.scheme_of(p.id)
	_crops.clear()
	_mirrors.clear()
	_dug.clear()
	_solids.clear()
	_was_in = p.player_room()
	_from.clear()
	_busy_rooms.clear()
	_t = 1.0
	_happy = 0.0
	_flash = 0.0
	_look = Vector2.ZERO
	_chips.clear()
	queue_redraw()


func is_animating() -> bool:
	return _t < 1.0


func finish_now() -> void:
	if _t < 1.0:
		_end_animation()


func play(outcome: Puzzle.Outcome, d: int) -> void:
	_from.clear()
	_look = Vector2(Puzzle.DIRS[d])
	var player: Puzzle.Travel
	var changed := false
	var jumped := false
	for travel in outcome.travels:
		if not (calm and travel.changed_room):  # nothing swells or shrinks across the view
			_from[travel.box] = travel.from_rect
		changed = changed or travel.changed_room
		jumped = jumped or travel.jumped
		if travel.box == puzzle.player():
			player = travel
	var frame := _full_frame()
	if player:
		frame = _to_view(_crop_in(player.frame, _was_in, player.turned))
	elif puzzle.player_room() != _was_in:
		changed = true
		frame = _frame_between(_was_in, puzzle.player_room())
		frame = _to_view(_crop_in(frame, _was_in, _climb_turned)) if frame.z > 0.0 else _full_frame()
	if player and player.jumped:
		_flash = 1.0
		_flash_color = Palette.NIGHT if outcome.infinite_exit else Palette.BONE
		frame = _full_frame()
	_start_animation(JUMP_TIME if jumped else ROOM_TIME if changed else STEP_TIME, frame)
	if not calm:
		for travel in outcome.travels:
			if not travel.jumped:
				_shed_chips(travel)


## A few chips stay behind each moving box, so it is easy to see what moved and from where.
func _shed_chips(travel: Puzzle.Travel) -> void:
	var now := puzzle.pos[travel.box]
	var unit := travel.from_rect.z
	var from := Vector2(travel.from_rect.x, travel.from_rect.y) + Vector2.ONE * unit * 0.5
	var way := (Vector2(now.y, now.z) + Vector2.ONE * 0.5 - from).normalized()
	for i in 6:
		var chip := Chip.new()
		chip.room = now.x
		chip.at = from + (way * randf_range(-0.42, 0.3) + way.orthogonal() * randf_range(-0.45, 0.45)) * unit
		chip.drift = (way.orthogonal() * randf_range(-0.45, 0.45) - way * randf_range(0.1, 0.6)) * unit
		chip.side = randf_range(0.12, 0.34) * unit
		chip.color = _box_color(travel.box).darkened(0.24 * (i % 2))
		_chips.push_back(chip)


## Slide everything from an earlier snapshot to the present positions.
func play_from(before: Array[Vector3i], time := REWIND_TIME) -> void:
	_from.clear()
	_chips.clear()
	for b in puzzle.boxes.size():
		var was := before[b]
		var now := puzzle.pos[b]
		if was == now or was.x < 0 or now.x < 0:
			continue
		var frame := _frame_between(was.x, now.x)
		if frame.z > 0.0:
			var unit := frame.z / puzzle.rooms[was.x].size
			var x := puzzle.rooms[was.x].size - 1 - was.y if _climb_turned else was.y
			_from[b] = Vector3(frame.x + x * unit, frame.y + was.z * unit, unit)
	var room_before := before[before.back().y].x
	var cam := _frame_between(room_before, puzzle.player_room())
	if cam.z > 0.0:
		cam = _to_view(_crop_in(cam, room_before, _climb_turned))
	_happy = 0.0
	_start_animation(time, cam if cam.z > 0.0 else _full_frame())


func bump(d: int) -> void:
	_look = Vector2(Puzzle.DIRS[d])
	_shake_dir = _look
	_shake = 1.0
	queue_redraw()


## Put a ring round a box, or round none.
func point_at(b: int) -> void:
	pointed = b
	queue_redraw()


func celebrate() -> void:
	_happy = 0.001
	queue_redraw()


func _start_animation(duration: float, cam: Vector3) -> void:
	_was_in = puzzle.player_room()
	_duration = duration
	if calm and duration > STEP_TIME:
		_duration = STEP_TIME
	_duration /= pace
	_cam_from = _full_frame() if calm else cam
	_t = 0.0
	_busy_rooms.clear()
	for b in _from:
		_mark_busy(puzzle.pos[b].x)
	queue_redraw()


func _mark_busy(r: int) -> void:
	while r >= 0 and not _busy_rooms.has(r):
		_busy_rooms[r] = true
		var b := puzzle.box_of(r)
		r = puzzle.pos[b].x if b >= 0 else -1


func _end_animation() -> void:
	_t = 1.0
	_from.clear()
	_busy_rooms.clear()
	queue_redraw()
	settled.emit()


func _full_frame() -> Vector3:
	return _to_view(_crop(puzzle.player_room()))


## The view is always the way the player sees it. A player who came through a mirror
## sees their room turned round, so left stays left on the screen.
func _to_view(rect: Vector3) -> Vector3:
	if puzzle.is_flipped(puzzle.player()):
		return _mirrored(rect, puzzle.rooms[puzzle.player_room()].size)
	return rect


static func _mirrored(rect: Vector3, across: float) -> Vector3:
	return Vector3(across - rect.x - rect.z, rect.y, rect.z)


## The square of cells worth looking at. An outermost room is trimmed to its
## floor plus one ring of wall; a room inside a box always shows its whole box.
func _crop(r: int) -> Vector3:
	if not _crops.has(r):
		var room := puzzle.rooms[r]
		var area := Rect2i(0, 0, room.size, room.size)
		if _is_outermost(r) and not room.hidden:
			var found := Rect2i()
			for y in room.size:
				for x in room.size:
					if not room.is_wall(x, y):
						var cell := Rect2i(x, y, 1, 1)
						found = found.merge(cell) if found.has_area() else cell
			area = found.grow(1).intersection(area)
		var side := maxf(maxi(area.size.x, area.size.y), 4.6)
		var center := Vector2(area.position) + Vector2(area.size) * 0.5
		_crops[r] = Vector3(center.x - side * 0.5, center.y - side * 0.5, side)
	return _crops[r]


## Room r's crop, given where the whole of room r sits in some other room.
func _crop_in(whole: Vector3, r: int, turned: bool) -> Vector3:
	var unit := whole.z / puzzle.rooms[r].size
	var crop := _mirrored(_crop(r), puzzle.rooms[r].size) if turned else _crop(r)
	return Vector3(whole.x + crop.x * unit, whole.y + crop.y * unit, crop.z * unit)


func _is_outermost(r: int) -> bool:
	return puzzle.box_of(r) < 0


## Room `a` measured in the coordinates of room `b`, or z == 0 when unrelated.
func _frame_between(a: int, b: int) -> Vector3:
	var up := _climb(a, b)
	if up.z > 0.0:
		return up
	var down := _climb(b, a)
	if down.z > 0.0:
		var size_a := float(puzzle.rooms[a].size)
		var size_b := float(puzzle.rooms[b].size)
		var k := size_b / down.z
		var x := size_b + (down.x - size_a) * k if _climb_turned else -down.x * k
		return Vector3(x, -down.y * k, size_a * k)
	return Vector3.ZERO


func _climb(a: int, b: int) -> Vector3:
	var rect := Vector3(0, 0, puzzle.rooms[a].size)
	_climb_turned = false
	for i in 5:
		if a == b:
			return rect
		var box := puzzle.box_of(a)
		if box < 0 or puzzle.pos[box].x < 0:
			break
		var size := puzzle.rooms[a].size
		var at := puzzle.pos[box]
		if puzzle.is_flipped(box):
			rect = _mirrored(rect, size)
			_climb_turned = not _climb_turned
		rect = Vector3(at.y + rect.x / size, at.z + rect.y / size, rect.z / size)
		a = at.x
	return Vector3.ZERO


func _process(delta: float) -> void:
	if puzzle == null or not is_visible_in_tree():
		return
	if _t < 1.0:
		_t = minf(1.0, _t + delta / _duration)
		if _t >= 1.0:
			_end_animation()
		queue_redraw()
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta / 0.7)
		queue_redraw()
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta / 0.14)
		queue_redraw()
	if _happy > 0.0 and _happy < 1.0:
		_happy = minf(1.0, _happy + delta / 0.6)
		queue_redraw()
	if not _chips.is_empty():
		for chip in _chips:
			chip.age += delta
		_chips = _chips.filter(func(chip: Chip) -> bool: return chip.age < CHIP_TIME)
		queue_redraw()
	_blink_wait -= delta
	if _blink_wait <= 0.0:
		_blink = 0.13
		_blink_wait = randf_range(2.5, 6.0)
		queue_redraw()
	elif _blink > 0.0:
		_blink -= delta
		if _blink <= 0.0:
			queue_redraw()


# ---- drawing --------------------------------------------------------------------

func _focus() -> Rect2:
	return focus if focus.has_area() else Rect2(Vector2.ZERO, size)


func _draw() -> void:
	if puzzle == null:
		return
	var stage := _focus()
	var room := puzzle.player_room()
	var rest := _full_frame()
	var n := rest.z
	var cam := rest
	if _t < 1.0:
		var k := _ease(_t)
		var side := _cam_from.z * pow(n / _cam_from.z, k)
		var along := k if is_equal_approx(n, _cam_from.z) else (side - _cam_from.z) / (n - _cam_from.z)
		cam = Vector3(lerpf(_cam_from.x, rest.x, along), lerpf(_cam_from.y, rest.y, along), side)
	var pad := 0.0 if preview else margin_cells * cam.z / n
	var cell := minf(stage.size.x, stage.size.y) / (cam.z + pad * 2.0)
	var center := Vector2(cam.x + cam.z * 0.5, cam.y + cam.z * 0.5)
	var origin := stage.get_center() - center * cell

	# Climb outwards until the view is covered or nothing is outside.
	var mirror := puzzle.is_flipped(puzzle.player())
	var top := room
	var top_origin := origin
	var top_cell := cell
	if not preview:
		var endless := true
		for i in MAX_CLIMB:
			var span := puzzle.rooms[top].size * top_cell
			if top_origin.x <= 0 and top_origin.y <= 0 and top_origin.x + span >= size.x and top_origin.y + span >= size.y:
				endless = false
				break
			var b := puzzle.box_of(top)
			if b < 0 or puzzle.pos[b].x < 0:
				endless = false
				break
			mirror = mirror != puzzle.is_flipped(b)
			var rect := _box_rect(b, mirror)
			var outer_cell := top_cell * puzzle.rooms[top].size / rect.z
			top_origin -= Vector2(rect.x, rect.y) * outer_cell
			top_cell = outer_cell
			top = puzzle.pos[b].x
		# A box standing in its own doorway has no outside to climb to: show the void.
		var night := endless or puzzle.rooms[top].hidden
		draw_rect(Rect2(Vector2.ZERO, size), Palette.NIGHT if night else _outside_color())
		if night:
			_draw_stars(Rect2(Vector2.ZERO, size), 60, 1.0)
		else:
			_draw_offcuts()
	_draw_room(top, top_origin, top_cell, 0, mirror)
	if top != room or top_cell != cell:
		_dim_outside(Rect2(origin, Vector2.ONE * puzzle.rooms[room].size * cell))

	if _flash > 0.0 and not calm:
		var c := _flash_color
		c.a = _flash * _flash
		draw_rect(Rect2(Vector2.ZERO, size), c)
		_draw_stars(Rect2(Vector2.ZERO, size), 40, _flash)


## Square offcuts lying about on the table.
func _draw_offcuts() -> void:
	var color := Palette.deep(_room_color(0), 0.17)
	for i in 70:
		var at := Vector2(fposmod(i * 0.61803 + 0.21, 1.0), fposmod(i * i * 0.3247 + i * 0.43, 1.0)) * size
		var side := size.y * (0.006 + 0.016 * fposmod(i * 0.377, 1.0))
		draw_rect(Rect2(at, Vector2(side, side)), color)


## Everything beyond the current room steps back a little.
func _dim_outside(inside: Rect2) -> void:
	var shade := Color(Color.BLACK, 0.12 * (_ease(_t) if _t < 1.0 else 1.0))
	var a := inside.position.clamp(Vector2.ZERO, size)
	var b := inside.end.clamp(Vector2.ZERO, size)
	draw_rect(Rect2(0, 0, size.x, a.y), shade)
	draw_rect(Rect2(0, b.y, size.x, size.y - b.y), shade)
	draw_rect(Rect2(0, a.y, a.x, b.y - a.y), shade)
	draw_rect(Rect2(b.x, a.y, size.x - b.x, b.y - a.y), shade)


func _ease(t: float) -> float:
	return 1.0 - pow(1.0 - t, 2.4)


## Where a box is right now, in its room's cells, or in the same room mirrored.
func _box_rect(b: int, mirror: bool) -> Vector3:
	var at := puzzle.pos[b]
	var rect := Vector3(at.y, at.z, 1.0)
	if _t < 1.0 and _from.has(b):
		rect = (_from[b] as Vector3).lerp(rect, _ease(_t))
	return _mirrored(rect, puzzle.rooms[at.x].size) if mirror else rect


## A long box has thick sides. Its doorways are drawn reaching right through them.
func _dug_out(r: int) -> Puzzle.Room:
	var room := puzzle.rooms[r]
	if room.area.size == Vector2i.ONE * room.size:
		return room
	if not _dug.has(r):
		var out := Puzzle.Room.new()
		out.name = room.name
		out.size = room.size
		out.area = room.area
		out.goals = room.goals
		out.walls = room.walls.duplicate()
		for y in room.size:
			for x in room.size:
				var door := Vector2i(x, y).clamp(room.area.position, room.area.end - Vector2i.ONE)
				if (door.x == x) != (door.y == y) and not room.is_wall(door.x, door.y):
					out.walls[y * room.size + x] = 0
		_dug[r] = out
	return _dug[r]


## Walls and goals of a room as they look from the other side.
func _mirror_of(r: int) -> Puzzle.Room:
	if not _mirrors.has(r):
		var room := _dug_out(r)
		var out := Puzzle.Room.new()
		out.name = room.name
		out.size = room.size
		out.area = room.area
		out.hidden = room.hidden
		out.walls = room.walls.duplicate()
		for i in out.walls.size():
			out.walls[i] = room.walls[i - i % room.size + room.size - 1 - i % room.size]
		for goal in room.goals:
			var turned := Puzzle.Goal.new()
			turned.cell = Vector2i(room.size - 1 - goal.cell.x, goal.cell.y)
			turned.type = goal.type
			out.goals.push_back(turned)
		_mirrors[r] = out
	return _mirrors[r]


func _draw_room(r: int, origin: Vector2, cell: float, depth: int, mirror: bool) -> void:
	var room := _mirror_of(r) if mirror else _dug_out(r)
	var n := room.size
	var full := Rect2(origin, Vector2(n, n) * cell)
	if not full.intersects(Rect2(Vector2.ZERO, size)):
		return
	var color := _room_color(r)
	if n * cell < MIN_ROOM_PX or depth > MAX_DEPTH:
		draw_rect(full, color)
		return

	var night := room.name in ["v", "w"]
	var tray := _is_outermost(r)
	if not night:
		_draw_floor(room, _floor_color(r), origin, cell, tray)
		_draw_markings(r, origin, cell)
	for goal in room.goals:
		_draw_goal(goal, origin + Vector2(goal.cell) * cell, cell, _floor_color(r))
	if not night:
		_draw_walls(room, color, origin, cell, tray)

	if cell > 8.0:
		_draw_chips(r, origin, cell, mirror)
	var moving: Array[int] = []
	for b in puzzle.boxes.size():
		if puzzle.pos[b].x != r:
			continue
		if _t < 1.0 and (_from.has(b) or (puzzle.boxes[b].inner >= 0 and _busy_rooms.has(puzzle.boxes[b].inner))):
			moving.push_back(b)
		else:
			_draw_box(b, _box_rect(b, mirror), origin, cell, depth, mirror)
	for b in moving:
		_draw_box(b, _box_rect(b, mirror), origin, cell, depth, mirror)
	if n == 1 and not tray:
		_draw_corners(full, color)
	if pointed >= 0 and puzzle.pos[pointed].x == r and depth <= 1:
		_draw_ring(_box_rect(pointed, mirror), origin, cell)
	for i in room.goals.size():
		if _t >= 1.0 and puzzle.is_covered(r, puzzle.rooms[r].goals[i]):
			_draw_covered(origin + Vector2(room.goals[i].cell) * cell, cell)


## Light on dark, so it shows on every paint and in every style.
func _draw_ring(at: Vector3, origin: Vector2, cell: float) -> void:
	var rect := Rect2(origin + Vector2(at.x, at.y) * cell, Vector2.ONE * cell * at.z)
	var s := minf(rect.size.x, 160.0)
	draw_rect(rect.grow(s * 0.05), Palette.INK, false, s * 0.13)
	draw_rect(rect.grow(s * 0.05), Palette.STAR, false, s * 0.065)


## A box with a single cell has no room for walls, so corners show that it is one.
func _draw_corners(rect: Rect2, color: Color) -> void:
	var long := rect.size.x * 0.32
	var thick := rect.size.x * 0.1
	for right in 2:
		for low in 2:
			var at := rect.position + Vector2(right, low) * rect.size
			var way := Vector2(1 - 2 * right, 1 - 2 * low)
			draw_rect(Rect2(at, way * Vector2(long, thick)).abs(), color)
			draw_rect(Rect2(at, way * Vector2(thick, long)).abs(), color)


## What a map paints on its floors. Levels have nothing there.
func _draw_markings(_r: int, _origin: Vector2, _cell: float) -> void:
	pass


func _room_color(r: int) -> Color:
	return Palette.paint(scheme, puzzle.rooms[r].name)


func _floor_color(r: int) -> Color:
	return Palette.deep(_room_color(r))


## The table the outermost room stands on.
func _outside_color() -> Color:
	return Palette.deep(_room_color(0), 0.1)


func _box_color(b: int) -> Color:
	var box := puzzle.boxes[b]
	match box.kind:
		Puzzle.Kind.PLAYER: return Palette.paint(scheme, "player")
		Puzzle.Kind.CRATE: return Palette.paint(scheme, "crate")
		Puzzle.Kind.INF: return Palette.NIGHT
		Puzzle.Kind.WALL: return _room_color(puzzle.pos[b].x)
	return _room_color(box.inner)


func _draw_chips(r: int, origin: Vector2, cell: float, mirror: bool) -> void:
	for chip in _chips:
		if chip.room != r:
			continue
		var left := 1.0 - chip.age / CHIP_TIME
		var at := chip.at + chip.drift * (1.0 - left * left)
		if mirror:
			at.x = puzzle.rooms[r].size - at.x
		var side := chip.side * cell * sqrt(left)
		draw_rect(Rect2(origin + at * cell - Vector2.ONE * side * 0.5, Vector2(side, side)), Color(chip.color, 0.75 * left))


func _draw_floor(room: Puzzle.Room, light: Color, origin: Vector2, cell: float, tray: bool) -> void:
	var n := room.size
	if tray:
		for y in n:
			for x in n:
				if not room.is_wall(x, y):
					draw_rect(Rect2(origin + Vector2(x, y) * cell, Vector2(cell, cell)).grow(0.6), light)
	else:
		draw_rect(Rect2(origin, Vector2(n, n) * cell), light)
	if cell < 5.0:
		return
	var dark := light.darkened(0.13)
	for y in n:
		for x in n:
			if room.is_wall(x, y):
				continue
			var passage := room.area.has_area() and not room.area.has_point(Vector2i(x, y))
			if passage or (x + y) % 2 == 1:
				draw_rect(Rect2(origin + Vector2(x, y) * cell, Vector2(cell, cell)), light.darkened(0.45) if passage else dark)


## Walls are one carved block: corners round off only where the block ends.
func _draw_walls(room: Puzzle.Room, color: Color, origin: Vector2, cell: float, tray: bool) -> void:
	var n := room.size
	var lip := color.darkened(0.24)
	var shade := Color(Color.BLACK, 0.22)
	var solid := _solid_cells(room, tray)
	var wide := n + 2  # solid has a ring around the room
	var seen := Rect2i(((-origin) / cell).floor(), (size / cell).ceil() + Vector2.ONE * 2.0).intersection(Rect2i(0, 0, n, n))
	var columns := range(seen.position.x, seen.end.x)
	var rows := range(seen.position.y, seen.end.y)
	if cell > 7.0:
		for y: int in rows:
			for x: int in columns:
				if solid[(y + 1) * wide + x + 1] and y + 1 < n and not room.is_wall(x, y + 1):
					draw_rect(Rect2(origin + Vector2(x, y + 1) * cell, Vector2(cell, cell * 0.1)), shade)
	var radius := cell * 0.2
	# Every front edge first, then every face, so an edge never marks the piece beside it.
	for layer in [0, 1]:
		for y: int in rows:
			for x: int in columns:
				var at := (y + 1) * wide + x + 1
				if not solid[at]:
					continue
				var up := solid[at - wide] != 0
				var down := solid[at + wide] != 0
				if layer == 0 and (down or cell < 7.0):
					continue
				var left := solid[at - 1] != 0
				var right := solid[at + 1] != 0
				# A little overlap hides the seams between neighbours.
				var rect := Rect2(origin + Vector2(x, y) * cell, Vector2(cell, cell)).grow_individual(1.0 if left else 0.0, 1.0 if up else 0.0, 1.0 if right else 0.0, 1.0 if down else 0.0)
				if cell < 7.0:
					draw_rect(rect, color)
					continue
				var bl := 0.0 if down or left else radius
				var br := 0.0 if down or right else radius
				if layer == 0:
					_block(rect.grow_individual(0, -cell * 0.5, 0, 0), lip, 0.0, 0.0, br, bl)
				else:
					var face := rect if down else rect.grow_individual(0, 0, 0, -cell * 0.17)
					_block(face, color, 0.0 if up or left else radius, 0.0 if up or right else radius, br, bl)


## Which cells to draw as wall, with one extra ring around the room. Worked out once.
func _solid_cells(room: Puzzle.Room, tray: bool) -> PackedByteArray:
	if not _solids.has(room):
		var n := room.size
		var cells := PackedByteArray()
		cells.resize((n + 2) * (n + 2))
		for y in range(-1, n + 1):
			for x in range(-1, n + 1):
				var inside := x >= 0 and y >= 0 and x < n and y < n
				var solid := room.is_wall(x, y) and (not tray or _touches_floor(room, x, y)) if inside else not tray
				cells[(y + 1) * (n + 2) + x + 1] = 1 if solid else 0
		_solids[room] = cells
	return _solids[room]


static func _touches_floor(room: Puzzle.Room, x: int, y: int) -> bool:
	for j in range(maxi(y - 1, 0), mini(y + 2, room.size)):
		for i in range(maxi(x - 1, 0), mini(x + 2, room.size)):
			if not room.is_wall(i, j):
				return true
	return false


func _block(rect: Rect2, color: Color, tl: float, tr: float, br: float, bl: float) -> void:
	if tl + tr + br + bl < 1.0:
		draw_rect(rect, color)
		return
	_style.bg_color = color
	_style.corner_radius_top_left = int(tl)
	_style.corner_radius_top_right = int(tr)
	_style.corner_radius_bottom_right = int(br)
	_style.corner_radius_bottom_left = int(bl)
	_style.corner_detail = clampi(int(maxf(maxf(tl, tr), maxf(br, bl)) / 3.0), 2, 10)
	draw_style_box(_style, rect)


func _round(rect: Rect2, color: Color, radius: float) -> void:
	_block(rect, color, radius, radius, radius, radius)


func _draw_box(b: int, at: Vector3, origin: Vector2, cell: float, depth: int, mirror: bool) -> void:
	var box := puzzle.boxes[b]
	var side := cell * at.z
	var rect := Rect2(origin + Vector2(at.x, at.y) * cell, Vector2(side, side))
	if puzzle.is_controlled(b) and _shake > 0.0:
		rect.position += _shake_dir * side * 0.09 * sin(_shake * PI)
	if not rect.grow(side).intersects(Rect2(Vector2.ZERO, size)) or side < 0.75:
		return
	var color := _box_color(b)
	if side < 4.0:
		draw_rect(rect, color)
		return
	if _seen_from_outside(side):
		_round(rect.grow_individual(-side * 0.02, -side * 0.5, -side * 0.02, side * 0.05), Color(Color.BLACK, 0.26), side * 0.16)
	match box.kind:
		Puzzle.Kind.PLAYER:
			_solid(rect, color)
		Puzzle.Kind.CRATE:
			_solid(rect, color)
			_draw_planks(rect, color.darkened(0.24))
		Puzzle.Kind.WALL:
			_draw_wall_block(b, rect, color)
		Puzzle.Kind.INF:
			_solid(rect, Palette.STAR)  # a pale edge, or it would sink into the floor
			_solid(rect.grow(-side * 0.035), color)
			_draw_infinity(rect, box.degree)
		_:
			_draw_container(b, rect, color, depth, mirror)
			if box.eyes and _seen_from_outside(side):
				_draw_rim_eyes(rect, puzzle.is_controlled(b))
			return
	if puzzle.is_controlled(b):
		_draw_face(rect)
	elif box.eyes:
		_draw_empty_eyes(rect)


func _draw_wall_block(_b: int, rect: Rect2, color: Color) -> void:
	var s := rect.size.x
	_round(rect, color.darkened(0.24), s * 0.08)
	_round(rect.grow_individual(0, 0, 0, -s * 0.14), color, s * 0.08)


## False when the view is inside this box, where marks on its lid would be huge.
func _seen_from_outside(side: float) -> bool:
	return side < minf(_focus().size.x, _focus().size.y) * 0.6


## A painted block: a darker front edge below a flat top.
func _solid(rect: Rect2, color: Color) -> void:
	var s := rect.size.x
	var inset := rect.grow(-s * 0.03)
	_round(inset, color.darkened(0.26), s * 0.17)
	_round(inset.grow_individual(0, 0, 0, -s * 0.11), color, s * 0.17)


func _draw_container(b: int, rect: Rect2, color: Color, depth: int, mirror: bool) -> void:
	var box := puzzle.boxes[b]
	var n := puzzle.rooms[box.inner].size
	var s := rect.size.x
	_draw_room(box.inner, rect.position, s / n, depth + 1, mirror != puzzle.is_flipped(b))
	# Rims scale with the box, so on one far bigger than the view they would hide everything.
	if s < 14.0 or s > maxf(size.x, size.y) * 1.5:
		return
	if box.kind == Puzzle.Kind.TWIN:
		# A twin is a second door into the same room: same inside, paler, double rim.
		draw_rect(rect, Color(Palette.BONE, 0.3))
		draw_rect(rect.grow(-s * 0.05), color, false, s * 0.03)
	elif box.kind == Puzzle.Kind.EPS:
		draw_rect(rect.grow(-s * 0.02), Palette.INK, false, maxf(1.5, s * 0.04))
		if _seen_from_outside(s):
			_draw_epsilon(rect, box.degree)
	elif _has_no_walls(box.inner) and _seen_from_outside(s):
		_draw_lip(rect, color)
	else:
		_draw_rim(rect, color)
	if puzzle.is_controlled(b):
		draw_rect(rect.grow(-s * 0.02), Palette.paint(scheme, "player"), false, maxf(1.5, s * 0.045))
	if puzzle.is_flipped(b) and _seen_from_outside(s):
		_draw_mirror_mark(rect)


func _draw_rim(rect: Rect2, color: Color) -> void:
	var s := rect.size.x
	draw_rect(rect.grow(-s * 0.012), color.darkened(0.3), false, maxf(1.0, s * 0.024))


## Every other room has walls in its corners.
func _has_no_walls(r: int) -> bool:
	var room := puzzle.rooms[r]
	if room.size == 1:
		return false
	var last := room.area.end - Vector2i.ONE
	for corner: Vector2i in [room.area.position, last, Vector2i(room.area.position.x, last.y), Vector2i(last.x, room.area.position.y)]:
		if not room.is_wall(corner.x, corner.y):
			return true
	return false


## With no walls to show its paint, a box would be a dark square on a dark floor. So it gets a bright edge.
func _draw_lip(rect: Rect2, color: Color) -> void:
	var s := rect.size.x
	draw_rect(rect.grow(-s * 0.035), color, false, maxf(2.0, s * 0.07))


## Two arrowheads pointing apart, in a corner where there is always wall.
func _draw_mirror_mark(rect: Rect2) -> void:
	var s := rect.size.x
	if s < 24.0:
		return
	var c := rect.position + Vector2(0.13, 0.87) * s
	draw_circle(c, s * 0.14, Palette.INK, true, -1.0, true)
	for way in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([c + Vector2(way * 0.105, 0) * s, c + Vector2(way * 0.022, -0.07) * s, c + Vector2(way * 0.022, 0.07) * s]), Palette.STAR)


## A room box keeps its eyes on its top rim, out of the way of what is inside.
func _draw_rim_eyes(rect: Rect2, awake: bool) -> void:
	var s := rect.size.x
	if s < 14.0:
		return
	for x in [0.2, 0.8]:
		_draw_eye(rect.position + Vector2(x, 0.055) * s, s * 0.105, awake)


## Nobody home: a solid block a player could take over.
func _draw_empty_eyes(rect: Rect2) -> void:
	var s := rect.size.x
	for x in [0.3, 0.7]:
		_draw_eye(rect.position + Vector2(x, 0.42) * s, s * 0.13, false)


func _draw_eye(at: Vector2, radius: float, awake: bool) -> void:
	draw_circle(at, radius * 1.22, Palette.INK, true, -1.0, true)
	draw_circle(at, radius, Palette.BONE, true, -1.0, true)
	if awake:
		draw_circle(at + _look * radius * 0.35, radius * 0.5, Palette.INK, true, -1.0, true)
	else:
		draw_circle(at, radius * 0.66, Palette.INK, true, -1.0, true)


func _draw_face(rect: Rect2) -> void:
	var s := rect.size.x
	var c := rect.position + Vector2(s * 0.5, s * 0.44) + _look * s * 0.07
	var gap := s * 0.17
	for side in [-1.0, 1.0]:
		var eye := c + Vector2(gap * side, 0)
		if _happy > 0.0:
			draw_arc(eye + Vector2(0, s * 0.05), s * 0.085, PI, TAU, 12, Palette.BONE, s * 0.05, true)
		elif _blink > 0.0 and not preview:
			_round(Rect2(eye - Vector2(s * 0.07, s * 0.018), Vector2(s * 0.14, s * 0.036)), Palette.BONE, s * 0.018)
		else:
			_round(Rect2(eye - Vector2(s * 0.065, s * 0.12), Vector2(s * 0.13, s * 0.24)), Palette.BONE, s * 0.065)
			if s > 12.0:
				draw_circle(eye + _look * s * 0.03 + Vector2(0, s * 0.02), s * 0.04, Palette.INK, true, -1.0, true)
	if s > 18.0:
		if _happy > 0.0:
			draw_arc(c + Vector2(0, s * 0.13), s * 0.12, 0.15, PI - 0.15, 14, Palette.BONE, s * 0.05, true)
		else:
			_round(Rect2(c + Vector2(-s * 0.06, s * 0.2), Vector2(s * 0.12, s * 0.035)), Palette.BONE, s * 0.017)


func _draw_planks(rect: Rect2, line: Color) -> void:
	var s := rect.size.x
	if s < 10.0 or not shapes:
		return
	for f in [0.34, 0.6]:
		draw_rect(Rect2(rect.position + Vector2(s * 0.03, s * f), Vector2(s * 0.94, s * 0.035)), line)
	if s > 26.0:
		for x in [0.15, 0.85]:
			for y in [0.2, 0.485, 0.75]:
				draw_circle(rect.position + Vector2(x, y) * s, s * 0.028, line, true, -1.0, true)


func _draw_infinity(rect: Rect2, degree: int) -> void:
	var s := rect.size.x
	var steps := clampi(int(s / 2.0), 24, 96)
	var wide := 0.36 / sqrt(degree)
	for row in degree:
		var c := rect.position + Vector2(0.5, 0.45 + (row - (degree - 1) * 0.5) * 0.3) * s
		var pts := PackedVector2Array()
		for i in steps + 1:
			var a := TAU * i / steps
			var k := wide * s / (1.0 + sin(a) * sin(a))
			pts.push_back(c + Vector2(cos(a) * k, sin(a) * cos(a) * k * 1.25))
		draw_polyline(pts, Palette.STAR, maxf(1.0, s * 0.075 / sqrt(degree)), true)
	if s > 40.0:
		_draw_stars(rect.grow(-s * 0.1), 9, 0.8)


## A badge on the corner, so the room inside stays readable.
func _draw_epsilon(rect: Rect2, degree: int) -> void:
	var s := rect.size.x
	var w := maxf(1.0, s * 0.05)
	for copy in degree:
		draw_circle(rect.position + Vector2(0.17 + copy * 0.2, 0.17) * s, s * 0.23, Palette.INK, true, -1.0, true)
	for copy in degree:
		var c := rect.position + Vector2(0.17 + copy * 0.2, 0.17) * s
		for up in [-1.0, 1.0]:
			var pts := PackedVector2Array()
			for i in 13:
				var a := lerpf(-0.25 * PI, -1.5 * PI, i / 12.0)
				pts.push_back(c + Vector2(0.01 + cos(a) * 0.075, up * (0.055 - sin(a) * 0.055)) * s)
			draw_polyline(pts, Palette.STAR, w, true)


## A plain frame takes any box, one with a face wants the player.
func _draw_goal(goal: Puzzle.Goal, at: Vector2, cell: float, ground: Color) -> void:
	if cell < 4.0:
		return
	var color := Palette.paint(scheme, "player") if goal.type == "@" else ground.lerp(Palette.BONE, 0.7)
	var rect := Rect2(at, Vector2(cell, cell)).grow(-cell * 0.09)
	_round(rect, color, cell * 0.14)
	_round(rect.grow(-cell * 0.075), ground.lerp(color, 0.16), cell * 0.08)
	if cell < 12.0:
		return
	if goal.type == "@":
		for side in [-1.0, 1.0]:
			_round(Rect2(at + Vector2(0.5 + 0.15 * side - 0.05, 0.36) * cell, Vector2(0.1, 0.2) * cell), color, cell * 0.05)
		_round(Rect2(at + Vector2(0.42, 0.65) * cell, Vector2(0.16, 0.04) * cell), color, cell * 0.02)


func _draw_covered(at: Vector2, cell: float) -> void:
	if cell < 8.0 or not _seen_from_outside(cell):
		return
	var grow := 0.0
	if _happy > 0.0 and _happy < 1.0:
		grow = sin(_happy * PI) * cell * 0.07
	_style.draw_center = false
	_style.border_color = Palette.BONE
	_style.set_border_width_all(maxi(1, int(cell * 0.055)))
	_block(Rect2(at, Vector2(cell, cell)).grow(-cell * 0.05 + grow), Palette.BONE, cell * 0.15, cell * 0.15, cell * 0.15, cell * 0.15)
	_style.set_border_width_all(0)
	_style.draw_center = true


func _draw_stars(area: Rect2, count: int, alpha: float) -> void:
	for i in count:
		# Fixed pseudo-random spread, so stars hold still between frames.
		var x := fposmod(i * 0.61803 + 0.13, 1.0)
		var y := fposmod(i * i * 0.3247 + i * 0.19, 1.0)
		var s := area.size.x * (0.0022 + 0.003 * fposmod(i * 0.377, 1.0))
		draw_circle(area.position + Vector2(x, y) * area.size, maxf(s, 0.7), Color(Palette.STAR, alpha * (0.35 + 0.6 * fposmod(i * 0.271, 1.0))))
