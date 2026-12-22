class_name MapView
extends BoardView
## The map: a long room of worlds, each a box with its levels set into the walls.
## It is a Puzzle like any other, so walking, going in and zooming are the game's own.

signal drawn  ## box_rects is up to date

const ACROSS := 19  # the outer room: eight worlds long, two high
const TALL := 7
const INSIDE := 7  # each world's room
const NEAR := 3.5  # how much of the outer room shows either side of the player
## Where levels sit in a world's walls: the main path runs along the top and down the
## right, the extras along the bottom and up the left. Doorways stay free.
const MAIN_SPOTS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(4, 0), Vector2i(5, 0), Vector2i(6, 1), Vector2i(6, 2), Vector2i(6, 4), Vector2i(6, 5)]
const SIDE_SPOTS: Array[Vector2i] = [Vector2i(1, 6), Vector2i(2, 6), Vector2i(4, 6), Vector2i(5, 6), Vector2i(0, 5), Vector2i(0, 4), Vector2i(0, 2), Vector2i(0, 1)]

const DETAIL := 24.0  # cells smaller than this are drawn plainly, to keep sixteen worlds cheap

var next := Vector2i(-1, -1)  # the level Play leads to
var spots := {}  # box -> Vector2i(world, level), or level -1 for a world
var box_rects := {}  # box -> where it was last drawn
var _box_for := {}  # the other way round
var _open := {}  # box -> whether it can be gone into
var _solved := {}  # box -> true once that level is solved
var _previews := {}  # box -> BoardView of the level inside
var _middle := 4.5  # the column the outer view is centred on
var _marks := Control.new()  # ticks and rings, above the previews
var _ticks: Array[Rect2] = []
var _ring := Rect2()


func _ready() -> void:
	super()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	add_child(_marks)


static func cell_of_world(w: int) -> Vector2i:
	var column := w >> 1
	return Vector2i(2 + column * 2, 2 if (w + column) % 2 == 0 else 4)


static func cell_of_level(w: int, i: int) -> Vector2i:
	var main := Catalog.main_count(w)
	return MAIN_SPOTS[i] if i < main else SIDE_SPOTS[i - main]


## The floor in front of a level.
static func cell_before(w: int, i: int) -> Vector2i:
	return cell_of_level(w, i).clamp(Vector2i.ONE, Vector2i.ONE * (INSIDE - 2))


static func build() -> Puzzle:
	var p := Puzzle.new()
	p.id = "map"
	p.add_room("O", ACROSS)
	for y in ACROSS:
		for x in ACROSS:
			p.rooms[0].walls[y * ACROSS + x] = 0 if x > 0 and x < ACROSS - 1 and y > 0 and y < TALL - 1 else 1
	p.add_box(Puzzle.Kind.PLAYER, "p", Vector3i(0, 1, 2))
	for w in Catalog.WORLDS.size():
		var r := p.add_room("world", INSIDE)
		for i in INSIDE:
			for j in INSIDE:
				var rim := i == 0 or j == 0 or i == INSIDE - 1 or j == INSIDE - 1
				p.rooms[r].walls[j * INSIDE + i] = 1 if rim and i != 3 and j != 3 else 0
		var at := cell_of_world(w)
		# Full and heavy, so walking against it always goes in.
		p.boxes[p.add_box(Puzzle.Kind.ROOM, "world", Vector3i(0, at.x, at.y), r)].heavy = true
	for w in Catalog.WORLDS.size():
		for i in Catalog.levels(w).size():
			var at := cell_of_level(w, i)
			p.rooms[w + 1].walls[at.y * INSIDE + at.x] = 0
			p.add_box(Puzzle.Kind.WALL, "level", Vector3i(w + 1, at.x, at.y))
	p.finish_setup()
	return p


func show_map() -> void:
	var p := build()
	spots.clear()
	_box_for.clear()
	var b := 1
	for w in Catalog.WORLDS.size():
		spots[b] = Vector2i(w, -1)
		b += 1
	for w in Catalog.WORLDS.size():
		for i in Catalog.levels(w).size():
			spots[b] = Vector2i(w, i)
			b += 1
	for box: int in spots:
		_box_for[spots[box]] = box
	read_progress()
	show_puzzle(p)


## What is open and solved, kept here so drawing does not work it out every frame.
func read_progress() -> void:
	next = Catalog.next_unsolved()
	_solved.clear()
	for box: int in spots:
		var spot: Vector2i = spots[box]
		_open[box] = Catalog.is_world_open(spot.x) if spot.y < 0 else Catalog.is_level_open(spot.x, spot.y)
		if spot.y >= 0 and Progress.is_solved(Catalog.levels(spot.x)[spot.y].id):
			_solved[box] = true
	queue_redraw()


func box_for(w: int, i := -1) -> int:
	return _box_for[Vector2i(w, i)]


func is_open(box: int) -> bool:
	return _open[box]


## The world the player is standing in, or -1 out on the floor.
func world_here() -> int:
	return puzzle.player_room() - 1


## Put the player somewhere without walking there.
func place_player(room: int, cell: Vector2i, facing: Vector2, slide: bool) -> void:
	var before := puzzle.snapshot()
	puzzle.pos[0] = Vector3i(room, cell.x, cell.y)
	prepare_previews()
	if slide:
		play_from(before, ROOM_TIME)
	else:
		_was_in = room
	_look = facing
	queue_redraw()


# ---- camera ---------------------------------------------------------------------

func _crop(r: int) -> Vector3:
	if r > 0:
		return Vector3(0, 0, INSIDE)
	if puzzle.player_room() == 0:
		# Near either end the view stops, so a wide screen is not half empty. The buttons
		# on the edge take about a cell and a half.
		var cell := minf(_focus().size.x, _focus().size.y) / (NEAR * 2.0 + margin_cells * 2.0)
		var end := clampf(size.x * 0.5 / maxf(cell, 1.0) - 1.6, 5.0, ACROSS * 0.5)
		_middle = clampf(puzzle.pos[0].y + 0.5, end, ACROSS - end)
	return Vector3(_middle - NEAR, 0, NEAR * 2.0)


## Out on the floor the view walks along with the player.
func play(outcome: Puzzle.Outcome, d: int) -> void:
	var was_in := _was_in
	var middle := _middle
	prepare_previews()
	super(outcome, d)
	if was_in == 0 and puzzle.player_room() == 0:
		_cam_from = Vector3(middle - NEAR, 0, NEAR * 2.0)


# ---- levels in the walls --------------------------------------------------------

## The world being looked into shows its real puzzles. The one just left keeps them
## until the view has finished backing out.
func prepare_previews() -> void:
	var here := world_here()
	if here < 0:
		return
	for box: int in _previews.keys():
		if spots[box].x != here:
			_previews[box].queue_free()
			_previews.erase(box)
	for i in Catalog.levels(here).size():
		var box := box_for(here, i)
		if _previews.has(box) or not is_open(box):
			continue
		var view := BoardView.new()
		view.preview = true
		view.shapes = shapes
		view.size = Vector2(200, 200)
		view.visible = false
		add_child(view)
		view.show_puzzle(LevelFile.build(Catalog.levels(here)[i]))
		_previews[box] = view
	move_child(_marks, -1)


func forget_previews() -> void:
	for box in _previews:
		_previews[box].queue_free()
	_previews.clear()
	prepare_previews()


func _draw() -> void:
	box_rects.clear()
	_ticks.clear()
	_ring = Rect2()
	super()
	_marks.queue_redraw()
	for box in _previews:
		if not box_rects.has(box):
			_previews[box].visible = false
	drawn.emit()


func _show_preview(b: int, rect: Rect2) -> void:
	var view: BoardView = _previews.get(b)
	if view == null:
		return
	view.visible = rect.size.x > 26.0
	view.modulate.a = clampf((rect.size.x - 26.0) / 30.0, 0.0, 1.0)
	view.scale = rect.size / view.size
	view.position = rect.position


# ---- drawing --------------------------------------------------------------------

func _room_color(r: int) -> Color:
	return Catalog.color(r - 1) if r > 0 else super(r)


func _floor_color(r: int) -> Color:
	return _room_color(r).lerp(Palette.BONE, 0.74) if r > 0 else super(r)


func _box_color(b: int) -> Color:
	return Catalog.color(spots[b].x) if spots.has(b) else super(b)


func _draw_box(b: int, at: Vector3, origin: Vector2, cell: float, depth: int, mirror: bool) -> void:
	if spots.has(b):
		box_rects[b] = Rect2(origin + Vector2(at.x, at.y) * cell, Vector2.ONE * cell * at.z)
	super(b, at, origin, cell, depth, mirror)


## Paths between the boxes: dark as far as the way is open, faint beyond.
func _draw_markings(r: int, origin: Vector2, cell: float) -> void:
	if cell < 5.0:
		return
	var half := Vector2.ONE * 0.5
	if r > 0:
		var main := Catalog.main_count(r - 1)
		for i in Catalog.levels(r - 1).size() - 1:
			if i != main - 1:
				_draw_path(Vector2(cell_before(r - 1, i)) + half, Vector2(cell_before(r - 1, i + 1)) + half, origin, cell, _room_color(r), is_open(box_for(r - 1, i + 1)), i < main)
		return
	for w in Catalog.WORLDS.size() - 1:
		_draw_path(Vector2(cell_of_world(w)) + half, Vector2(cell_of_world(w + 1)) + half, origin, cell, Palette.WOOD, is_open(box_for(w + 1)), true)
	if cell < 30.0 or cell > 260.0:
		return
	var font_size := int(cell * 0.255)
	for w in Catalog.WORLDS.size():
		var at := cell_of_world(w)
		var y := at.y - 0.16 if at.y < 3 else at.y + 1.3
		var ink := Palette.INK if is_open(box_for(w)) else Palette.INK_SOFT
		draw_string(Kit.DISPLAY, origin + Vector2(at.x - 0.5, y) * cell, Catalog.WORLDS[w].name, HORIZONTAL_ALIGNMENT_CENTER, cell * 2.0, font_size, ink)


## Two straight pieces, turning at the far corner.
func _draw_path(from: Vector2, to: Vector2, origin: Vector2, cell: float, color: Color, open: bool, main: bool) -> void:
	var line := Color(color, 0.8 if open else 0.28)
	var wide := cell * (0.2 if main else 0.1)
	var corner := Vector2(to.x, from.y)
	for piece: Array in [[from, corner], [corner, to]]:
		var a: Vector2 = piece[0]
		var b: Vector2 = piece[1]
		if a.is_equal_approx(b):
			continue
		draw_line(origin + a * cell, origin + b * cell, line, wide)


func _draw_iron(_rect: Rect2, _n: int, _full: bool) -> void:
	pass  # these are places, not puzzles


func _draw_container(b: int, rect: Rect2, color: Color, depth: int, mirror: bool) -> void:
	super(b, rect, color, depth, mirror)
	if not _seen_from_outside(rect.size.x) or rect.size.x < 20.0:
		return
	if not is_open(b):
		draw_rect(rect, Color(Palette.PAPER_DEEP, 0.72))
		_draw_padlock(rect, Palette.INK_SOFT)
	elif spots[b].x == next.x:
		_ring = rect


func _draw_rim(rect: Rect2, color: Color) -> void:
	if _seen_from_outside(rect.size.x):  # inside, it would run across the levels
		super(rect, color)


## A level: shut and dark, half lit, or fully lit and ticked once it is solved.
func _draw_wall_block(b: int, rect: Rect2, color: Color) -> void:
	if not spots.has(b):
		super(b, rect, color)
		return
	var s := rect.size.x
	var solved := _solved.has(b)
	if not is_open(b):
		_round(rect, color.darkened(0.3), s * 0.1)
		if s > 24.0:
			_draw_padlock(rect, color.lerp(Palette.BONE, 0.3))
		return
	_solid(rect, _lid(b, color))
	_show_preview(b, Rect2(rect.position + Vector2(0.13, 0.08) * s, Vector2.ONE * s * 0.74))
	if spots[b] == next:
		_ring = rect
	if solved:
		_ticks.push_back(rect)


func _lid(b: int, color: Color) -> Color:
	if not _open[b]:
		return color.darkened(0.3)
	return Palette.BONE if _solved.has(b) else color.lerp(Palette.BONE, 0.45)


func _draw_room(r: int, origin: Vector2, cell: float, depth: int, mirror: bool) -> void:
	if r == 0 or cell >= DETAIL or cell * INSIDE < MIN_ROOM_PX:
		super(r, origin, cell, depth, mirror)
		return
	var full := Rect2(origin, Vector2.ONE * INSIDE * cell)
	if not full.intersects(Rect2(Vector2.ZERO, size)):
		return
	var color := _room_color(r)
	draw_rect(full, _floor_color(r))
	for x: float in [0.0, 4.0]:
		for y: float in [0.0, 4.0]:
			var far := Vector2(6.0 if x > 0.0 else 0.0, 6.0 if y > 0.0 else 0.0)
			draw_rect(Rect2(origin + Vector2(x, far.y) * cell, Vector2(3, 1) * cell), color)
			draw_rect(Rect2(origin + Vector2(far.x, y) * cell, Vector2(1, 3) * cell), color)
	_draw_markings(r, origin, cell)
	_draw_chips(r, origin, cell, mirror)
	if _open[box_for(r - 1)]:
		for i in Catalog.levels(r - 1).size():
			var b := box_for(r - 1, i)
			var lid := Rect2(origin + Vector2(cell_of_level(r - 1, i)) * cell, Vector2.ONE * cell)
			draw_rect(lid.grow(-cell * 0.08), _lid(b, color))
			if _previews.has(b):
				box_rects[b] = lid
				_show_preview(b, Rect2(lid.position + Vector2(0.13, 0.08) * cell, Vector2.ONE * cell * 0.74))
	if puzzle.player_room() == r:
		_draw_box(0, _box_rect(0, mirror), origin, cell, depth, mirror)


func _draw_marks() -> void:
	if _ring.has_area():
		_marks.draw_rect(_ring.grow(-_ring.size.x * 0.01), Palette.PLAYER, false, maxf(2.0, _ring.size.x * 0.05))
	for rect in _ticks:
		var s := rect.size.x
		var c := rect.position + Vector2(0.83, 0.77) * s
		var k := s * 0.09
		_marks.draw_circle(c, s * 0.16, Palette.INK, true, -1.0, true)
		_marks.draw_polyline(PackedVector2Array([c + Vector2(-0.8, 0.0) * k, c + Vector2(-0.2, 0.6) * k, c + Vector2(0.9, -0.7) * k]), Palette.STAR, k * 0.45, true)


func _draw_padlock(rect: Rect2, line: Color) -> void:
	var c := rect.get_center() + Vector2(0, rect.size.y * 0.05)
	var s := rect.size.x * 0.22
	draw_arc(c + Vector2(0, -s * 0.35), s * 0.5, PI, TAU, 16, line, s * 0.24, true)
	draw_rect(Rect2(c + Vector2(-s * 0.8, -s * 0.35), Vector2(s * 1.6, s * 1.2)), line)
