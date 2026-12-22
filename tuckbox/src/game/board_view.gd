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

## Fraction of a cell left visible around the room, so the outside stays in sight.
@export var margin_cells := 0.55
## Previews skip surroundings, blinking and the starry flash.
@export var preview := false

var puzzle: Puzzle
var shapes := true
var calm := false  # reduce motion

var _from := {}  # box -> Vector3 it is travelling from
var _eaten := {}  # box -> Vector3 where it vanished, w/ room in _eaten_room
var _eaten_room := {}
var _was_in := 0  # room the player was in before the current move
var _crops := {}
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
var _style := StyleBoxFlat.new()


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style.anti_aliasing_size = 0.75
	set_process(not preview)


func show_puzzle(p: Puzzle) -> void:
	puzzle = p
	_crops.clear()
	_was_in = p.player_room()
	_from.clear()
	_eaten.clear()
	_busy_rooms.clear()
	_t = 1.0
	_happy = 0.0
	_flash = 0.0
	_look = Vector2.ZERO
	queue_redraw()


func is_animating() -> bool:
	return _t < 1.0


func finish_now() -> void:
	if _t < 1.0:
		_end_animation()


func play(outcome: Puzzle.Outcome, d: int) -> void:
	_from.clear()
	_eaten.clear()
	_eaten_room.clear()
	_look = Vector2(Puzzle.DIRS[d])
	var player: Puzzle.Travel
	var changed := false
	var jumped := false
	for travel in outcome.travels:
		if travel.eaten:
			_eaten[travel.box] = travel.from_rect
		else:
			_from[travel.box] = travel.from_rect
			changed = changed or travel.changed_room
			jumped = jumped or travel.jumped
			if travel.box == 0:
				player = travel
	for travel in outcome.travels:
		# An eaten box vanishes in the cell its eater now holds.
		if travel.eaten:
			for other in outcome.travels:
				if not other.eaten and puzzle.pos[other.box].x >= 0 \
						and Vector2(puzzle.pos[other.box].y, puzzle.pos[other.box].z) == Vector2(travel.from_rect.x, travel.from_rect.y):
					_eaten_room[travel.box] = puzzle.pos[other.box].x
	var frame := _crop_in(player.frame, _was_in)
	if player.jumped:
		_flash = 1.0
		_flash_color = Palette.NIGHT if outcome.infinite_exit else Palette.BONE
		frame = _full_frame()
	_start_animation(JUMP_TIME if jumped else ROOM_TIME if changed else STEP_TIME, frame)


## Slide everything from an earlier set of positions to the present one.
func play_from(before: Array[Vector3i]) -> void:
	_from.clear()
	_eaten.clear()
	for b in puzzle.boxes.size():
		var was := before[b]
		var now := puzzle.pos[b]
		if was == now or was.x < 0 or now.x < 0:
			continue
		var frame := _frame_between(was.x, now.x)
		if frame.z > 0.0:
			var unit := frame.z / puzzle.rooms[was.x].size
			_from[b] = Vector3(frame.x + was.y * unit, frame.y + was.z * unit, unit)
	var cam := _frame_between(before[0].x, puzzle.player_room())
	if cam.z > 0.0:
		cam = _crop_in(cam, before[0].x)
	_happy = 0.0
	_start_animation(REWIND_TIME, cam if cam.z > 0.0 else _full_frame())


func bump(d: int) -> void:
	_look = Vector2(Puzzle.DIRS[d])
	_shake_dir = _look
	_shake = 1.0
	queue_redraw()


func celebrate() -> void:
	_happy = 0.001
	queue_redraw()


func _start_animation(duration: float, cam: Vector3) -> void:
	_was_in = puzzle.player_room()
	_duration = duration
	if calm and duration > STEP_TIME:
		_duration = STEP_TIME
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
	_eaten.clear()
	_busy_rooms.clear()
	queue_redraw()
	settled.emit()


func _full_frame() -> Vector3:
	return _crop(puzzle.player_room())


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
func _crop_in(whole: Vector3, r: int) -> Vector3:
	var unit := whole.z / puzzle.rooms[r].size
	var crop := _crop(r)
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
		return Vector3(-down.x * k, -down.y * k, size_a * k)
	return Vector3.ZERO


func _climb(a: int, b: int) -> Vector3:
	var rect := Vector3(0, 0, puzzle.rooms[a].size)
	for i in 5:
		if a == b:
			return rect
		var box := puzzle.box_of(a)
		if box < 0 or puzzle.pos[box].x < 0:
			break
		var size := puzzle.rooms[a].size
		var at := puzzle.pos[box]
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

func _draw() -> void:
	if puzzle == null:
		return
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
	var cell := minf(size.x, size.y) / (cam.z + pad * 2.0)
	var center := Vector2(cam.x + cam.z * 0.5, cam.y + cam.z * 0.5)
	var origin := size * 0.5 - center * cell

	# Climb outwards until the view is covered or nothing is outside.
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
			var rect := _box_rect(b)
			var outer_cell := top_cell * puzzle.rooms[top].size / rect.z
			top_origin -= Vector2(rect.x, rect.y) * outer_cell
			top_cell = outer_cell
			top = puzzle.pos[b].x
		# A box standing in its own doorway has no outside to climb to: show the void.
		var night := endless or puzzle.rooms[top].hidden
		draw_rect(Rect2(Vector2.ZERO, size), Palette.NIGHT if night else Palette.PAPER)
		if night:
			_draw_stars(Rect2(Vector2.ZERO, size), 60, 1.0)
	_draw_room(top, top_origin, top_cell, 0)
	if top != room or top_cell != cell:
		_dim_outside(Rect2(origin, Vector2.ONE * puzzle.rooms[room].size * cell))

	if _flash > 0.0 and not calm:
		var c := _flash_color
		c.a = _flash * _flash
		draw_rect(Rect2(Vector2.ZERO, size), c)
		_draw_stars(Rect2(Vector2.ZERO, size), 40, _flash)


## Everything beyond the current room steps back a little.
func _dim_outside(inside: Rect2) -> void:
	var shade := Color(Palette.INK, 0.3 * (_ease(_t) if _t < 1.0 else 1.0))
	var a := inside.position.clamp(Vector2.ZERO, size)
	var b := inside.end.clamp(Vector2.ZERO, size)
	draw_rect(Rect2(0, 0, size.x, a.y), shade)
	draw_rect(Rect2(0, b.y, size.x, size.y - b.y), shade)
	draw_rect(Rect2(0, a.y, a.x, b.y - a.y), shade)
	draw_rect(Rect2(b.x, a.y, size.x - b.x, b.y - a.y), shade)


func _ease(t: float) -> float:
	return 1.0 - pow(1.0 - t, 2.4)


## Where a box is right now, in its room's cells.
func _box_rect(b: int) -> Vector3:
	var at := puzzle.pos[b]
	var rest := Vector3(at.y, at.z, 1.0)
	if _t < 1.0 and _from.has(b):
		return (_from[b] as Vector3).lerp(rest, _ease(_t))
	return rest


func _draw_room(r: int, origin: Vector2, cell: float, depth: int) -> void:
	var room := puzzle.rooms[r]
	var n := room.size
	var full := Rect2(origin, Vector2(n, n) * cell)
	if not full.intersects(Rect2(Vector2.ZERO, size)):
		return
	var color := Palette.room(room.name)
	if n * cell < MIN_ROOM_PX or depth > MAX_DEPTH:
		draw_rect(full, color)
		return

	var night := room.name in ["v", "w"]
	var tray := _is_outermost(r)
	if not night:
		_draw_floor(room, origin, cell, tray)
	for goal in room.goals:
		_draw_goal(goal, origin + Vector2(goal.cell) * cell, cell)
	if not night:
		_draw_walls(room, color, origin, cell, tray)

	var moving: Array[int] = []
	for b in puzzle.boxes.size():
		if puzzle.pos[b].x != r:
			continue
		if _t < 1.0 and (_from.has(b) or (puzzle.boxes[b].inner >= 0 and _busy_rooms.has(puzzle.boxes[b].inner))):
			moving.push_back(b)
		else:
			_draw_box(b, _box_rect(b), origin, cell, depth)
	for b in _eaten:
		if _t < 1.0 and _eaten_room.get(b, -1) == r:
			var rect: Vector3 = _eaten[b]
			var s := 1.0 - _ease(_t)
			_draw_box(b, Vector3(rect.x + (1.0 - s) * 0.5, rect.y + (1.0 - s) * 0.5, s), origin, cell, depth)
	for b in moving:
		_draw_box(b, _box_rect(b), origin, cell, depth)
	for goal in room.goals:
		if puzzle.is_covered(r, goal) and _t >= 1.0:
			_draw_covered(origin + Vector2(goal.cell) * cell, cell)


func _draw_floor(room: Puzzle.Room, origin: Vector2, cell: float, tray: bool) -> void:
	var light := Palette.floor_of(room.name)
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
	var dark := light.darkened(0.055)
	for y in n:
		for x in n:
			if (x + y) % 2 == 1 and not room.is_wall(x, y):
				draw_rect(Rect2(origin + Vector2(x, y) * cell, Vector2(cell, cell)), dark)


## Walls are one carved block: corners round off only where the block ends.
func _draw_walls(room: Puzzle.Room, color: Color, origin: Vector2, cell: float, tray: bool) -> void:
	var n := room.size
	var lip := color.darkened(0.24)
	var shade := Color(Palette.INK, 0.13)
	var solid := func(x: int, y: int) -> bool:
		if x < 0 or y < 0 or x >= n or y >= n:
			return not tray
		return room.is_wall(x, y) and (not tray or _touches_floor(room, x, y))
	if cell > 7.0:
		for y in n:
			for x in n:
				if solid.call(x, y) and y + 1 < n and not room.is_wall(x, y + 1):
					draw_rect(Rect2(origin + Vector2(x, y + 1) * cell, Vector2(cell, cell * 0.1)), shade)
	var radius := cell * 0.2
	# Every front edge first, then every face, so an edge never marks the piece beside it.
	for layer in [0, 1]:
		for y in n:
			for x in n:
				if not solid.call(x, y):
					continue
				var up: bool = solid.call(x, y - 1)
				var down: bool = solid.call(x, y + 1)
				if layer == 0 and (down or cell < 7.0):
					continue
				var left: bool = solid.call(x - 1, y)
				var right: bool = solid.call(x + 1, y)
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


func _draw_box(b: int, at: Vector3, origin: Vector2, cell: float, depth: int) -> void:
	var box := puzzle.boxes[b]
	var side := cell * at.z
	var rect := Rect2(origin + Vector2(at.x, at.y) * cell, Vector2(side, side))
	if b == 0 and _shake > 0.0:
		rect.position += _shake_dir * side * 0.09 * sin(_shake * PI)
	if not rect.grow(side).intersects(Rect2(Vector2.ZERO, size)) or side < 0.75:
		return
	var inner_name := puzzle.rooms[box.inner].name if box.inner >= 0 else ""
	var color := Palette.box(box.kind, box.name, inner_name)
	if side < 4.0:
		draw_rect(rect, color)
		return
	if _seen_from_outside(side):
		_round(rect.grow_individual(-side * 0.02, -side * 0.5, -side * 0.02, side * 0.05), Color(Palette.INK, 0.16), side * 0.16)
	match box.kind:
		Puzzle.Kind.PLAYER:
			_solid(rect, color)
			_draw_face(rect)
		Puzzle.Kind.CRATE:
			_solid(rect, color)
			_draw_planks(rect, color.darkened(0.24))
		Puzzle.Kind.GREEN:
			_solid(rect, color)
			_draw_mouth(rect)
		Puzzle.Kind.INF:
			_solid(rect, color)
			_draw_infinity(rect)
		_:
			_draw_container(b, rect, color, depth)


## False when the view is inside this box, where marks on its lid would be huge.
func _seen_from_outside(side: float) -> bool:
	return side < minf(size.x, size.y) * 0.6


## A painted block: a darker front edge below a flat top.
func _solid(rect: Rect2, color: Color) -> void:
	var s := rect.size.x
	var inset := rect.grow(-s * 0.03)
	_round(inset, color.darkened(0.26), s * 0.17)
	_round(inset.grow_individual(0, 0, 0, -s * 0.11), color, s * 0.17)


func _draw_container(b: int, rect: Rect2, color: Color, depth: int) -> void:
	var box := puzzle.boxes[b]
	var n := puzzle.rooms[box.inner].size
	var s := rect.size.x
	_draw_room(box.inner, rect.position, s / n, depth + 1)
	# Rims scale with the box, so on one far bigger than the view they would hide everything.
	if s < 14.0 or s > maxf(size.x, size.y) * 1.5:
		return
	if box.kind == Puzzle.Kind.TWIN:
		# A twin is a second door into the same room: same inside, paler, double rim.
		draw_rect(rect, Color(Palette.BONE, 0.42))
		draw_rect(rect.grow(-s * 0.05), color, false, s * 0.03)
	elif box.kind == Puzzle.Kind.EPS:
		draw_rect(rect.grow(-s * 0.02), Palette.INK, false, maxf(1.5, s * 0.04))
		if _seen_from_outside(s):
			_draw_epsilon(rect)
	else:
		draw_rect(rect.grow(-s * 0.012), color.darkened(0.3), false, maxf(1.0, s * 0.024))
		if box.heavy:
			_draw_iron(rect, n, puzzle.is_full(b))


## Iron corners on a heavy box. While it is full they reach right to the doorways.
func _draw_iron(rect: Rect2, n: int, full: bool) -> void:
	var s := rect.size.x
	var thick := s * 0.075
	var arm := s * (n / 2) / n if full else s * 0.2
	for x in [0.0, 1.0]:
		for y in [0.0, 1.0]:
			var corner := rect.position + Vector2(x, y) * s
			var inward := Vector2(1.0 - 2.0 * x, 1.0 - 2.0 * y)
			draw_rect(Rect2(corner, Vector2(arm, thick) * inward).abs(), Palette.IRON)
			draw_rect(Rect2(corner, Vector2(thick, arm) * inward).abs(), Palette.IRON)
			if s > 40.0:
				draw_circle(corner + inward * thick * 0.5, thick * 0.24, Palette.BONE, true, -1.0, true)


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


func _draw_mouth(rect: Rect2) -> void:
	var s := rect.size.x
	if s < 10.0 or not shapes:
		return
	var p := rect.position
	_round(Rect2(p + Vector2(0.14, 0.3) * s, Vector2(0.72, 0.4) * s), Palette.INK, s * 0.09)
	for i in 4:
		var x := 0.17 + i * 0.165
		draw_colored_polygon(PackedVector2Array([p + Vector2(x, 0.3) * s, p + Vector2(x + 0.165, 0.3) * s, p + Vector2(x + 0.0825, 0.45) * s]), Palette.BONE)
	for i in 3:
		var x := 0.2525 + i * 0.165
		draw_colored_polygon(PackedVector2Array([p + Vector2(x, 0.7) * s, p + Vector2(x + 0.165, 0.7) * s, p + Vector2(x + 0.0825, 0.55) * s]), Palette.BONE)


func _draw_infinity(rect: Rect2) -> void:
	var s := rect.size.x
	var c := rect.position + Vector2(0.5, 0.45) * s
	var pts := PackedVector2Array()
	var steps := clampi(int(s / 2.0), 24, 96)
	for i in steps + 1:
		var a := TAU * i / steps
		var k := 0.36 * s / (1.0 + sin(a) * sin(a))
		pts.push_back(c + Vector2(cos(a) * k, sin(a) * cos(a) * k * 1.25))
	draw_polyline(pts, Palette.STAR, maxf(1.0, s * 0.075), true)
	if s > 40.0:
		_draw_stars(rect.grow(-s * 0.1), 9, 0.8)


## A badge on the corner, so the room inside stays readable.
func _draw_epsilon(rect: Rect2) -> void:
	var s := rect.size.x
	var c := rect.position + Vector2(0.17, 0.17) * s
	draw_circle(c, s * 0.23, Palette.INK, true, -1.0, true)
	var w := maxf(1.0, s * 0.05)
	for up in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for i in 13:
			var a := lerpf(-0.25 * PI, -1.5 * PI, i / 12.0)
			pts.push_back(c + Vector2(0.01 + cos(a) * 0.075, up * (0.055 - sin(a) * 0.055)) * s)
		draw_polyline(pts, Palette.STAR, w, true)


## Goals repeat the pattern of the box they want, so colour is never the only cue.
func _draw_goal(goal: Puzzle.Goal, at: Vector2, cell: float) -> void:
	if cell < 4.0:
		return
	var color := Palette.CRATE
	match goal.type:
		"@": color = Palette.PLAYER
		"%": color = Palette.GREEN
		"*": color = Palette.CRATE.darkened(0.12)
		_: color = Palette.room(goal.type)
	var rect := Rect2(at, Vector2(cell, cell)).grow(-cell * 0.09)
	_round(rect, color, cell * 0.14)
	_round(rect.grow(-cell * 0.075), color.lerp(Palette.BONE, 0.72), cell * 0.08)
	if cell < 12.0:
		return
	match goal.type:
		"@":
			for side in [-1.0, 1.0]:
				_round(Rect2(at + Vector2(0.5 + 0.15 * side - 0.05, 0.36) * cell, Vector2(0.1, 0.2) * cell), color, cell * 0.05)
			_round(Rect2(at + Vector2(0.42, 0.65) * cell, Vector2(0.16, 0.04) * cell), color, cell * 0.02)
		"*":
			for f in [0.36, 0.6]:
				draw_rect(Rect2(at + Vector2(0.17, f) * cell, Vector2(0.66, 0.045) * cell), color)
		"%":
			var zig := PackedVector2Array()
			for i in 7:
				zig.push_back(at + Vector2(0.23 + i * 0.09, 0.42 if i % 2 == 0 else 0.58) * cell)
			draw_polyline(zig, color, cell * 0.055, true)
		_:
			# a small box with its doorways open
			var inner := Rect2(at + Vector2(0.3, 0.3) * cell, Vector2(0.4, 0.4) * cell)
			draw_rect(inner, color, false, cell * 0.07)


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
