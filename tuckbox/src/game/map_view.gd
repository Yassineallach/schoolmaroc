class_name MapView
extends BoardView
## The map: a long room of worlds, each a box with its levels standing about inside.
## It is a Puzzle like any other, so walking, going in and zooming are the game's own.

signal drawn  ## box_rects is up to date

const TALL := 7
const INSIDE := 9  # each world's room, and how much of a bigger one is seen at once
const BIG := 15  # the room of a world with more levels than fit in that
const NEAR := 3.5  # how much of the outer room shows either side of the player
## Where levels stand in a world. The main path winds through the room and the extras branch
## off it. Rows 2, 4 and 6 and the doorways stay free to walk in. Worlds take turns to be
## seen as written, turned, or in a mirror.
const FEW: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(6, 1), Vector2i(6, 3), Vector2i(6, 5), Vector2i(4, 5), Vector2i(3, 5)]
const FEW_EXTRAS: Array[Vector2i] = [Vector2i(2, 3), Vector2i(4, 3), Vector2i(6, 7), Vector2i(1, 5), Vector2i(3, 7), Vector2i(1, 7)]
const MANY: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(5, 1), Vector2i(6, 1), Vector2i(6, 3), Vector2i(5, 3), Vector2i(3, 3), Vector2i(2, 3), Vector2i(2, 5), Vector2i(3, 5), Vector2i(5, 5), Vector2i(6, 5)]
const MANY_EXTRAS: Array[Vector2i] = [Vector2i(2, 7), Vector2i(5, 7), Vector2i(7, 7), Vector2i(3, 7), Vector2i(7, 3), Vector2i(1, 5)]
## In a big room, pairs of levels stand in rows. The path goes along one row and back along the next.
const BIG_COLUMNS: Array[int] = [2, 3, 5, 6, 8, 9, 11, 12]
const BIG_ROWS: Array[int] = [1, 3, 5, 9, 11]  # the middle one, with the doors at its ends, stays clear
const BIG_EXTRAS: Array[Vector2i] = [Vector2i(5, 13), Vector2i(6, 13), Vector2i(8, 13), Vector2i(9, 13), Vector2i(11, 13), Vector2i(12, 13)]

const DETAIL := 24.0  # cells smaller than this are drawn plainly, to keep the outer view cheap

const SIDE := Color("8fc1e8")

const WAIT := 0.5  # after coming back to the map, before it shows what is new there
const RATTLE := 0.34  # a padlock before it gives
const MOST_NEWS := 8  # more than this at once is a setting, not something the player did

static var _seen_open := {}  # spot -> whether the player has seen it open
static var _seen_solved := {}
static var _paths := {}  # world and level -> the level its path starts from

var next := Vector2i(-1, -1)  # the level Play leads to
var spots := {}  # box -> Vector2i(world, level), or level -1 for a world
var box_rects := {}  # box -> where it was last drawn
var _box_for := {}  # the other way round
var _open := {}  # box -> whether it can be gone into
var _solved := {}  # box -> true once that level is solved
var _previews := {}  # box -> BoardView of the level inside
var _middle := 4.5  # the column the outer view is centred on
var _big_middle := Vector2.ONE * BIG * 0.5  # the same inside a big room
var _marks := Control.new()  # ticks and rings, above the previews
var _ticks: Array[Rect2] = []
var _tick_sizes: Array[float] = []
var _toughs: Array[Rect2] = []
var _ring := Rect2()
var _news := {}  # box -> how long its padlock has been giving way. Until then it still looks shut
var _new_ticks := {}  # box -> how long ago it was ticked
var _rattles := {}  # box -> from 1 down to 0
var _news_wait := WAIT


func _ready() -> void:
	super()
	margin_cells = 0.25
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	move_child(sparks, -1)


static func across() -> int:
	return (Catalog.WORLDS.size() + 1) / 2 * 2 + 3


static func cell_of_world(w: int) -> Vector2i:
	var column := w >> 1
	return Vector2i(2 + column * 2, 2 if (w + column) % 2 == 0 else 4)


## How many cells across a world's room is.
static func inside(w: int) -> int:
	return BIG if Catalog.main_count(w) > MANY.size() else INSIDE


## The middle of a world's room, in line with its doorways.
static func middle_of(w: int) -> Vector2i:
	return Vector2i.ONE * (inside(w) / 2)


static func cell_of_level(w: int, i: int) -> Vector2i:
	var main := Catalog.main_count(w)
	if inside(w) == BIG:
		if i >= main:
			return BIG_EXTRAS[i - main]
		var row := i / BIG_COLUMNS.size()
		var column := i % BIG_COLUMNS.size()
		return Vector2i(BIG_COLUMNS[column if row % 2 == 0 else -1 - column], BIG_ROWS[row])
	var few := main <= FEW.size()
	var at: Vector2i
	if main == 0:  # nothing but extras
		at = MANY[i] if i < MANY.size() else MANY_EXTRAS[i - MANY.size()]
	elif i < main:
		at = FEW[i] if few else MANY[i]
	else:
		at = FEW_EXTRAS[i - main] if few else MANY_EXTRAS[i - main]
	if w % 4 in [1, 2]:
		at.x = INSIDE - 1 - at.x
	return at if w % 2 == 0 else Vector2i(at.y, at.x)


## The level a path leads on from: the one before, or for an extra the nearest on the main path.
static func comes_after(w: int, i: int) -> int:
	var main := Catalog.main_count(w)
	if i < main or main == 0:
		return i - 1
	if _paths.has(Vector2i(w, i)):
		return _paths[Vector2i(w, i)]
	var here := cell_of_level(w, i)
	var best := 0
	for j in main:
		var gap := (cell_of_level(w, j) - here).abs()
		var gap_best := (cell_of_level(w, best) - here).abs()
		if gap.x + gap.y < gap_best.x + gap_best.y:
			best = j
	_paths[Vector2i(w, i)] = best
	return best


## A free piece of floor beside a level.
static func cell_before(w: int, i: int) -> Vector2i:
	var taken := {}
	for j in Catalog.levels(w).size():
		taken[cell_of_level(w, j)] = true
	var at := cell_of_level(w, i)
	for d in [Vector2i.DOWN, Vector2i.UP, Vector2i.RIGHT, Vector2i.LEFT]:
		var next_to: Vector2i = at + d
		if not taken.has(next_to) and Rect2i(1, 1, inside(w) - 2, inside(w) - 2).has_point(next_to):
			return next_to
	return middle_of(w)


static func build() -> Puzzle:
	var p := Puzzle.new()
	p.id = "map"
	var wide := across()
	p.add_room("O", wide)
	for y in wide:
		for x in wide:
			p.rooms[0].walls[y * wide + x] = 0 if x > 0 and x < wide - 1 and y > 0 and y < TALL - 1 else 1
	p.add_box(Puzzle.Kind.PLAYER, "p", Vector3i(0, 1, 2))
	for w in Catalog.WORLDS.size():
		var n := inside(w)
		var r := p.add_room("world", n)
		for i in n:
			for j in n:
				var rim := i == 0 or j == 0 or i == n - 1 or j == n - 1
				p.rooms[r].walls[j * n + i] = 1 if rim and i != n / 2 and j != n / 2 else 0
		var at := cell_of_world(w)
		# It never moves, so walking against it always goes in.
		p.boxes[p.add_box(Puzzle.Kind.ROOM, "world", Vector3i(0, at.x, at.y), r)].fixed = true
	for w in Catalog.WORLDS.size():
		for i in Catalog.levels(w).size():
			var at := cell_of_level(w, i)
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
	_find_news()
	queue_redraw()


## What has opened or been solved since the player last saw it.
func _find_news() -> void:
	_news.clear()
	_news_wait = WAIT
	for box: int in _new_ticks.keys():
		if calm or not _solved.has(box):
			_new_ticks.erase(box)
	if not calm and not _seen_open.is_empty():
		for box: int in spots:
			if _open[box] and not _seen_open.get(spots[box], false):
				_news[box] = 0.0
			if _solved.has(box) and not _seen_solved.has(spots[box]):
				_new_ticks[box] = -WAIT
		if _news.size() > MOST_NEWS:
			_news.clear()
		if _new_ticks.size() > MOST_NEWS:
			_new_ticks.clear()
	_seen_solved.clear()
	for box: int in spots:
		_seen_open[spots[box]] = _open[box] and not _news.has(box)
		if _solved.has(box):
			_seen_solved[spots[box]] = true


## Take everything there is for seen, so that what the first puzzle of a visit opens is news.
static func take_as_seen() -> void:
	for w in Catalog.WORLDS.size():
		_seen_open[Vector2i(w, -1)] = Catalog.is_world_open(w)
		for i in Catalog.levels(w).size():
			_seen_open[Vector2i(w, i)] = Catalog.is_level_open(w, i)
			if Progress.is_solved(Catalog.levels(w)[i].id):
				_seen_solved[Vector2i(w, i)] = true


func _looks_open(box: int) -> bool:
	return _open[box] and not _news.has(box)


## It does not open.
func rattle(box: int) -> void:
	if calm:
		return
	_rattles[box] = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	super(delta)
	if not is_visible_in_tree():
		return
	for box: int in _rattles.keys():
		_rattles[box] -= delta / 0.3
		if _rattles[box] <= 0.0:
			_rattles.erase(box)
		queue_redraw()
	for box: int in _new_ticks.keys():
		_new_ticks[box] += delta
		if _new_ticks[box] > 0.4:
			_new_ticks.erase(box)
		queue_redraw()
	if _news.is_empty() or is_animating():
		return
	_news_wait -= delta
	if _news_wait > 0.0:
		return
	for box: int in _news:  # one after the other, and only where the player can see it
		if not _in_view(box):
			continue
		_news[box] += delta
		if _news[box] >= RATTLE:
			_give_way(box)
		queue_redraw()
		return


func _in_view(box: int) -> bool:
	if not box_rects.has(box) or (spots[box].y < 0) != (world_here() < 0):
		return false
	var rect: Rect2 = box_rects[box]
	return rect.size.x > 30.0 and Rect2(Vector2.ZERO, size).has_point(rect.get_center())


func _give_way(box: int) -> void:
	_news.erase(box)
	_news_wait = 0.12
	_seen_open[spots[box]] = true
	_across = false
	jolt(box, 0.22)
	_glows[box] = 1.0
	var at := puzzle.pos[box]
	var middle := Vector2(at.y, at.z) + Vector2.ONE * 0.5
	var color := Catalog.color(spots[box].x)
	sparks.burst(at.x, middle, 12, 0.12, 3.6, [color.lightened(0.2), color, Palette.BONE])
	sparks.ring(at.x, middle, 0.9, 0.9, Palette.BONE)
	Sound.play("open", -5.0)
	Progress.buzz(20)


## How far to the side a padlock is right now, as a part of its box.
func _shaken(box: int) -> float:
	if _news.has(box) and _news[box] > 0.0:
		return sin(_news[box] / RATTLE * TAU * 3.0) * 0.06
	return sin(_rattles[box] * TAU * 2.0) * 0.07 * _rattles[box] if _rattles.has(box) else 0.0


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
		return Vector3(0, 0, INSIDE) if inside(r - 1) == INSIDE else _crop_big(r)
	if puzzle.player_room() == 0:
		# Near either end the view stops, so a wide screen is not half empty. The buttons
		# on the edge take about a cell and a half.
		var cell := minf(_focus().size.x, _focus().size.y) / (NEAR * 2.0 + margin_cells * 2.0)
		var end := clampf(size.x * 0.5 / maxf(cell, 1.0) - 1.6, 5.0, across() * 0.5)
		_middle = clampf(puzzle.pos[0].y + 0.5, end, across() - end)
	return Vector3(_middle - NEAR, 0, NEAR * 2.0)


## A big room is seen a part at a time, and never past its walls.
func _crop_big(r: int) -> Vector3:
	if puzzle.player_room() == r:
		var cell := minf(_focus().size.x, _focus().size.y) / (INSIDE + margin_cells * 2.0)
		var half := Vector2(clampf(_focus().size.x * 0.5 / maxf(cell, 1.0), INSIDE * 0.5, BIG * 0.5), INSIDE * 0.5)
		var at := Vector2(puzzle.pos[0].y, puzzle.pos[0].z) + Vector2.ONE * 0.5
		_big_middle = at.clamp(half, Vector2.ONE * BIG - half)
	return Vector3(_big_middle.x - INSIDE * 0.5, _big_middle.y - INSIDE * 0.5, INSIDE)


## Out on the floor, and in a big room, the view walks along with the player.
func play(outcome: Puzzle.Outcome, d: int) -> void:
	var was_in := _was_in
	var middle := Vector2(_middle, 0) if was_in == 0 else _big_middle
	prepare_previews()
	super(outcome, d)
	if was_in != puzzle.player_room():
		return
	if was_in == 0:
		_cam_from = Vector3(middle.x - NEAR, 0, NEAR * 2.0)
	elif inside(was_in - 1) == BIG:
		_cam_from = Vector3(middle.x - INSIDE * 0.5, middle.y - INSIDE * 0.5, INSIDE)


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
		var view := Dress.board(Dress.style_of(Catalog.levels(here)[i]))
		view.preview = true
		view.shapes = shapes
		view.size = Vector2(200, 200)
		view.visible = false
		add_child(view)
		view.show_puzzle(LevelFile.build(Catalog.levels(here)[i]))
		_previews[box] = view
	move_child(_marks, -1)
	if sparks:
		move_child(sparks, -1)


func forget_previews() -> void:
	for box in _previews:
		_previews[box].queue_free()
	_previews.clear()
	prepare_previews()


func _draw() -> void:
	box_rects.clear()
	_ticks.clear()
	_tick_sizes.clear()
	_toughs.clear()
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
	rect = _bend * rect
	view.visible = rect.size.x > 26.0
	view.modulate.a = clampf((rect.size.x - 26.0) / 30.0, 0.0, 1.0)
	view.scale = rect.size / view.size
	view.position = rect.position


# ---- drawing --------------------------------------------------------------------

func _room_color(r: int) -> Color:
	return Catalog.color(r - 1) if r > 0 else Palette.WOOD


func _floor_color(r: int) -> Color:
	return Palette.deep(_room_color(r))


func _box_color(b: int) -> Color:
	return Catalog.color(spots[b].x) if spots.has(b) else Palette.PLAYER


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
		var world := r - 1
		for i in Catalog.levels(world).size():
			var from := comes_after(world, i)
			if from >= 0:
				var side := Catalog.is_side(world, i)
				_draw_path(Vector2(cell_of_level(world, from)) + half, Vector2(cell_of_level(world, i)) + half, origin, cell, _room_color(r), _looks_open(box_for(world, i)), not side)
		return
	for w in Catalog.WORLDS.size() - 1:
		_draw_path(Vector2(cell_of_world(w)) + half, Vector2(cell_of_world(w + 1)) + half, origin, cell, Palette.WOOD, _looks_open(box_for(w + 1)), true)
	if cell < 30.0 or cell > 260.0:
		return
	var font_size := int(cell * 0.255)
	for w in Catalog.WORLDS.size():
		var at := cell_of_world(w)
		var y := at.y - 0.16 if at.y < 3 else at.y + 1.3
		var ink := Palette.BONE if _looks_open(box_for(w)) else Color(Palette.BONE, 0.55)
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


func _draw_container(b: int, rect: Rect2, color: Color, depth: int, mirror: bool) -> void:
	super(b, rect, color, depth, mirror)
	if not _seen_from_outside(rect.size.x) or rect.size.x < 20.0:
		return
	if not _looks_open(b):
		draw_rect(rect, Color(Palette.deep(Palette.WOOD), 0.72))
		_draw_padlock(Rect2(rect.position + Vector2(_shaken(b) * rect.size.x, 0), rect.size), Color(Palette.BONE, 0.75))
	elif spots[b].x == next.x:
		_ring = _bend * rect


func _draw_rim(rect: Rect2, color: Color) -> void:
	if _seen_from_outside(rect.size.x):  # inside, it would run across the levels
		super(rect, color)


## A level: shut and dark, half lit, or fully lit and ticked once it is solved.
func _draw_wall_block(b: int, rect: Rect2, color: Color) -> void:
	if not spots.has(b):
		super(b, rect, color)
		return
	var s := rect.size.x
	var edge := _edge_of(b, color)
	if not _looks_open(b):
		_round(rect.grow(-s * 0.05), edge.darkened(0.45), s * 0.1)
		_round(rect.grow(-s * 0.12), Palette.deep(color, 0.12), s * 0.06)
		if s > 24.0:
			_draw_padlock(Rect2(rect.position + Vector2(_shaken(b) * s, 0), rect.size), Color(edge.lerp(Palette.BONE, 0.3), 0.7))
		return
	_solid(rect, edge)
	_show_preview(b, Rect2(rect.position + Vector2(0.09, 0.06) * s, Vector2.ONE * s * 0.82))
	if spots[b] == next:
		_ring = _bend * rect
	if s > 30.0 and Catalog.is_tough(spots[b].x, spots[b].y):
		_toughs.push_back(_bend * rect)
	if _solved.has(b):
		var k := 1.0
		if _new_ticks.has(b):  # stamped on
			var t := clampf(_new_ticks[b] / 0.3, 0.0, 1.0) - 1.0
			k = 1.0 + 2.7 * t * t * t + 1.7 * t * t
		if k > 0.02:
			_ticks.push_back(_bend * rect)
			_tick_sizes.push_back(k)


## An extra off to the side of the main path has a pale blue edge, and a tough one a red one.
func _edge_of(b: int, color: Color) -> Color:
	if not _is_branch(b):
		return color
	return Palette.PLAYER if Catalog.is_tough(spots[b].x, spots[b].y) else SIDE


func _is_branch(b: int) -> bool:
	return spots[b].y >= Catalog.main_count(spots[b].x) and Catalog.main_count(spots[b].x) > 0


func _draw_room(r: int, origin: Vector2, cell: float, depth: int, mirror: bool) -> void:
	var n := INSIDE if r == 0 else inside(r - 1)
	if r == 0 or cell >= DETAIL or cell * n < MIN_ROOM_PX:
		super(r, origin, cell, depth, mirror)
		return
	var full := Rect2(origin, Vector2.ONE * n * cell)
	if not full.intersects(Rect2(Vector2.ZERO, size)):
		return
	var color := _room_color(r)
	draw_rect(full, _floor_color(r))
	var far := n - 1.0
	var door := n / 2
	for along: float in [0.0, door + 1.0]:
		for across_it: float in [0.0, far]:
			draw_rect(Rect2(origin + Vector2(along, across_it) * cell, Vector2(door, 1) * cell), color)
			draw_rect(Rect2(origin + Vector2(across_it, along) * cell, Vector2(1, door) * cell), color)
	_draw_markings(r, origin, cell)
	_draw_chips(r, origin, cell, mirror)
	if _looks_open(box_for(r - 1)):
		for i in Catalog.levels(r - 1).size():
			var b := box_for(r - 1, i)
			var lid := Rect2(origin + Vector2(cell_of_level(r - 1, i)) * cell, Vector2.ONE * cell)
			var edge := _edge_of(b, color)
			draw_rect(lid.grow(-cell * 0.08), edge if _solved.has(b) else edge.darkened(0.45))
			if _previews.has(b):
				box_rects[b] = lid
				_show_preview(b, Rect2(lid.position + Vector2(0.09, 0.06) * cell, Vector2.ONE * cell * 0.82))
	if puzzle.player_room() == r:
		_draw_box(0, _box_rect(0, mirror), origin, cell, depth, mirror)


func _draw_marks() -> void:
	if _ring.has_area():
		var out := 0.02
		if _beat < BEAT_TIME:  # it breathes now and then, together with the player
			out += 0.05 * sin(PI * _beat / BEAT_TIME)
		_marks.draw_rect(_ring.grow(_ring.size.x * out), Palette.BONE, false, maxf(2.0, _ring.size.x * 0.055))
	for rect in _toughs:  # two horns, so that the red edge is not the only sign
		var s := rect.size.x
		for side: float in [0.24, 0.76]:
			var foot := rect.position + Vector2(side, 0.05) * s
			_marks.draw_colored_polygon(PackedVector2Array([foot + Vector2(-0.1, 0) * s, foot + Vector2((side - 0.5) * 0.24, -0.17) * s, foot + Vector2(0.1, 0) * s]), Palette.PLAYER)
	for i in _ticks.size():
		var s := _ticks[i].size.x
		var c := _ticks[i].position + Vector2(0.83, 0.77) * s
		s *= _tick_sizes[i]
		var k := s * 0.09
		_marks.draw_circle(c, s * 0.16, Palette.INK, true, -1.0, true)
		_marks.draw_polyline(PackedVector2Array([c + Vector2(-0.8, 0.0) * k, c + Vector2(-0.2, 0.6) * k, c + Vector2(0.9, -0.7) * k]), Palette.STAR, k * 0.45, true)


func _draw_padlock(rect: Rect2, line: Color) -> void:
	var c := rect.get_center() + Vector2(0, rect.size.y * 0.05)
	var s := rect.size.x * 0.22
	draw_arc(c + Vector2(0, -s * 0.35), s * 0.5, PI, TAU, 16, line, s * 0.24, true)
	draw_rect(Rect2(c + Vector2(-s * 0.8, -s * 0.35), Vector2(s * 1.6, s * 1.2)), line)
