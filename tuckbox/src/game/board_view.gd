class_name BoardView
extends Control
## Draws a Puzzle: the room the player is in, what surrounds it, and the live
## interior of every box down to a few pixels. Also used for the small previews.

signal settled  ## the running animation has finished

const STEP_TIME := 0.12
const ROOM_TIME := 0.28
const DIM := 0.12  # how dark it is outside the room the player is in
const TWIN_TIME := 0.6  # how far into the zoom the view leaves the twin it went in by
const JUMP_TIME := 0.55
const REWIND_TIME := 0.09
const MIN_ROOM_PX := 5.0
const MAX_DEPTH := 14
const MAX_CLIMB := 4  # each level is 5 to 7 times bigger, and floats run out
const CHIP_TIME := 0.8
const JOLT_TIME := 0.3
const COVER_TIME := 0.3  # a goal closing round what has come to it
const KICK_TIME := 0.32
const BEAT_TIME := 1.1
const CROUCH := 0.1  # before a jump for joy
const HOP := 0.34
const SMEAR := 0.4  # how far behind the trail of a move is, as a part of the move


## A splinter of paint left where a box has just been.
class Chip:
	var room: int
	var at: Vector2  # in the room's cells
	var drift: Vector2
	var side: float
	var color: Color
	var age := 0.0


## A box giving way for a moment and springing back.
class Jolt:
	var across: bool  # squashed from left and right, not from above and below
	var strength: float
	var lean: Vector2  # what it is pressed against, or zero
	var age := 0.0


## Fraction of a cell left visible around the room, so the outside stays in sight.
@export var margin_cells := 0.55
## Previews skip surroundings, blinking and the starry flash.
@export var preview := false
## The part of the view the current room is fitted into. The surroundings fill the rest.
var focus := Rect2()
## All there is between the buttons, for rooms laid out side by side.
var between := Rect2()

var puzzle: Puzzle
var scheme := 0  # which of the palette's coats of paint
var shapes := true
var calm := false  # reduce motion
var pace := 1.0  # how much faster than usual things move
var pointed := -1  # a box to point out, for a hint
var zoom := 1.0  # how much faster than usual the view goes in and out of boxes. At 0 it cuts
var hurry := 1.0  # the same as pace, for one move
var apart := false  # every room laid out by itself, and no zooming
var grid := false  # lines between the cells
var eyes := true  # they look where they go, and blink
var flying := true:  # chips, stars and rings
	set(value):
		flying = value
		if sparks:
			sparks.off = not value

var _ways := PackedInt32Array()  # the boxes the player has just gone into, innermost first, if one is a twin
var _player_depth := 0  # how many rooms round the one the player is in are drawn too
var _from := {}  # box -> Vector3 it is travelling from
var _was_in := 0  # room the player was in before the current move
var _left_by := -1  # the twin the view goes back out of, when a step is taken back
var _climb_by := -1  # the twin the last _frame_between went out by
var _climb_turned := false  # whether the last _frame_between went through a mirror
var _crops := {}
var _mirrors := {}  # room -> the same room seen in a mirror
var _dug := {}  # long room -> itself with passages through the padding
var _solids := {}  # room -> which of its cells are drawn as wall
var _busy_rooms := {}  # rooms that contain something moving
var _t := 1.0
var _duration := STEP_TIME
var _cam_from := Vector3.ZERO
var _pad_from := 0.0
var _room_from := Vector3.ZERO  # the whole room the view was in, or z == 0 when it cuts
var _dim_from := false  # whether anything lay outside it
var _doors := {}  # box -> the box it is on its way into
var _door := -1  # the box the room being drawn lies in
var _flash := 0.0
var _flash_color := Palette.NIGHT
var _shake := 0.0
var _shake_dir := Vector2.ZERO
var _look := Vector2.ZERO
var _blink := 0.0
var _blink_wait := 3.0
var _happy := 0.0
var _chips: Array[Chip] = []
var _spare: Array[Chip] = []  # to be used again
var sparks: Sparks  # what flies above the boxes. Previews have none
var fresh := 0  # goals that were covered by the last step
var _covered := {}  # the goals that are, as (room, x, y)
var _rooms_at := {}  # room -> x, y and cell size as last drawn, and its width if in a mirror
var _bend := Transform2D.IDENTITY  # of the box being drawn, and the boxes round it
var _jolts := {}  # box -> Jolt
var _glows := {}  # box -> from 1 down to 0
var _gives := {}  # box -> how much it is squashed half way through the move
var _lands := {}  # box -> how hard it arrives
var _across := false  # the move goes left or right
var _rewinding := false
var _outcome: Puzzle.Outcome  # of the move that is being shown
var _closing := {}  # goal -> how long ago it began to close. Below zero it still waits
var _kick := Vector2.ZERO  # the whole view, for the few big moments
var _kick_age := KICK_TIME
var _party := INF  # how long ago it was solved
var _hops := 0
var _beat := BEAT_TIME
var _blinks := 0
var _ring_age := 1.0
var _no := 0.0  # shaking its head
var _style := StyleBoxFlat.new()


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style.anti_aliasing_size = 0.75
	if not preview:
		sparks = Sparks.new()
		sparks.where = func(r: int) -> Vector4: return _rooms_at.get(r, Vector4.ZERO)
		sparks.light = _shine()
		sparks.ink = _shade()
		sparks.off = not flying
		add_child(sparks)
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
	_still()
	_covered = _covered_now()
	queue_redraw()


## Nothing gives, flies or shakes any more.
func _still() -> void:
	_bend = Transform2D.IDENTITY
	_outcome = null
	_rewinding = false
	for moving: Dictionary in [_jolts, _glows, _gives, _lands, _closing]:
		moving.clear()
	_kick_age = KICK_TIME
	_party = INF
	_beat = BEAT_TIME
	_ring_age = 1.0
	_no = 0.0
	fresh = 0
	if sparks:
		sparks.clear()


## What changes rooms is simply there, instead of swelling or shrinking across the view.
func _cuts() -> bool:
	return calm or apart or zoom <= 0.0


func is_animating() -> bool:
	return _t < 1.0


func finish_now() -> void:
	if _t < 1.0:
		_end_animation()


func play(outcome: Puzzle.Outcome, d: int) -> void:
	_from.clear()
	_look = Vector2(Puzzle.DIRS[d])
	_outcome = outcome
	_rewinding = false
	_party = INF
	_across = d % 2 == 1
	_jolts.clear()
	_gives.clear()
	_lands.clear()
	var player: Puzzle.Travel
	var changed := false
	var jumped := false
	_ways.clear()
	_doors.clear()
	for travel in _whole_journeys(outcome.travels):
		if not (_cuts() and travel.changed_room):
			_from[travel.box] = travel.from_rect
			if not travel.into.is_empty():
				_doors[travel.box] = puzzle.box_of(puzzle.pos[travel.box].x) if travel.jumped else travel.into[-1]
		changed = changed or travel.changed_room
		jumped = jumped or travel.jumped
		if travel.box == puzzle.player():
			player = travel
		if not calm:
			_lands[travel.box] = 0.17 if travel.changed_room else 0.1
			if not travel.changed_room and not travel.jumped:  # it stretches out when it runs, and braces when it pushes
				_gives[travel.box] = 0.07 if outcome.pushed else -0.09
	if player and not player.jumped and not _cuts() and Array(player.into).any(func(b: int) -> bool: return puzzle.boxes[b].kind == Puzzle.Kind.TWIN):
		_ways = player.into.duplicate()
		_ways.reverse()
	var frame := Vector3(0, 0, puzzle.rooms[_was_in].size)
	var turned := false
	if player:
		frame = player.frame
		turned = player.turned
	elif puzzle.player_room() != _was_in:
		changed = true
		frame = _frame_between(_was_in, puzzle.player_room(), puzzle.snapshot())
		turned = _climb_turned
	if player and player.jumped:
		_flash = 1.0
		_flash_color = Palette.NIGHT if outcome.infinite_exit else Palette.BONE
		kick(_look, 0.07)
		frame = Vector3.ZERO
	_start_animation(JUMP_TIME if jumped else ROOM_TIME if changed else STEP_TIME, frame, turned)
	if not calm and flying:
		for travel in outcome.travels:
			if not travel.jumped and not (_cuts() and travel.changed_room):
				_shed_chips(travel)


## With two players one box can move twice in a step. That is one journey to look at.
func _whole_journeys(travels: Array[Puzzle.Travel]) -> Array[Puzzle.Travel]:
	var out: Array[Puzzle.Travel] = []
	for travel in travels:
		var first := out.find_custom(func(t: Puzzle.Travel) -> bool: return t.box == travel.box)
		if first < 0:
			out.push_back(travel)
			continue
		var whole := Puzzle.Travel.new()
		var halfway := puzzle.rooms[travel.from_room].size
		whole.box = travel.box
		whole.from_room = out[first].from_room
		whole.from_rect = _within(out[first].from_rect, travel, halfway)
		whole.frame = _within(out[first].frame, travel, halfway)
		whole.changed_room = travel.changed_room or out[first].changed_room
		whole.jumped = travel.jumped or out[first].jumped
		whole.turned = travel.turned != out[first].turned
		whole.into = out[first].into + travel.into
		out[first] = whole
	return out


## A rect from the room a journey began in, in the cells of the room it ended in.
static func _within(rect: Vector3, travel: Puzzle.Travel, across: int) -> Vector3:
	var unit := travel.frame.z / across
	var from := _mirrored(rect, across) if travel.turned else rect
	return Vector3(travel.frame.x + from.x * unit, travel.frame.y + from.y * unit, from.z * unit)


## A few chips stay behind each moving box, so it is easy to see what moved and from where.
func _shed_chips(travel: Puzzle.Travel) -> void:
	var now := puzzle.pos[travel.box]
	var unit := travel.from_rect.z
	var from := Vector2(travel.from_rect.x, travel.from_rect.y) + Vector2.ONE * unit * 0.5
	var way := (Vector2(now.y, now.z) + Vector2.ONE * 0.5 - from).normalized()
	for i in 6:
		var chip: Chip = _spare.pop_back() if not _spare.is_empty() else Chip.new()
		chip.age = 0.0
		chip.room = now.x
		chip.at = from + (way * randf_range(-0.42, 0.3) + way.orthogonal() * randf_range(-0.45, 0.45)) * unit
		chip.drift = (way.orthogonal() * randf_range(-0.45, 0.45) - way * randf_range(0.1, 0.6)) * unit
		chip.side = randf_range(0.12, 0.34) * unit
		chip.color = _box_color(travel.box).darkened(0.24 * (i % 2))
		_chips.push_back(chip)


## Slide everything from an earlier snapshot to the present positions.
func play_from(before: Array[Vector3i], time := REWIND_TIME) -> void:
	_from.clear()
	_ways.clear()
	_doors.clear()
	_chips.clear()
	_still()
	_rewinding = true
	_covered = _covered_now()
	_left_by = -1
	for b in puzzle.boxes.size():
		var was := before[b]
		var now := puzzle.pos[b]
		if was == now or was.x < 0 or now.x < 0 or was.x != now.x and _cuts():
			continue
		var frame := _frame_between(was.x, now.x, before, b)
		if frame.z > 0.0:
			var unit := frame.z / puzzle.rooms[was.x].size
			var x := puzzle.rooms[was.x].size - 1 - was.y if _climb_turned else was.y
			var here := Rect2(-0.01, -0.01, puzzle.rooms[now.x].size + 0.02, puzzle.rooms[now.x].size + 0.02)
			var there := Rect2(frame.x + x * unit, frame.y + was.z * unit, unit, unit)
			if there.grow(0.02).encloses(here.grow(-0.01)):
				continue  # it goes back into itself, and would hide everything as it shrank
			_from[b] = Vector3(there.position.x, there.position.y, unit)
			if not here.encloses(there):
				_doors[b] = puzzle.box_of(now.x)
	var room_before := before[before.back().y].x
	var cam := _frame_between(room_before, puzzle.player_room(), before, puzzle.player())
	_left_by = _climb_by
	_was_in = room_before
	_happy = 0.0
	_start_animation(time, cam, _climb_turned)


func bump(d: int) -> void:
	_look = Vector2(Puzzle.DIRS[d])
	_shake_dir = _look
	_shake = 1.0
	queue_redraw()
	if calm:
		return
	_across = d % 2 == 1
	jolt(puzzle.player(), 0.2, _look)
	var at := puzzle.pos[puzzle.player()]
	var way := Puzzle.DIRS[Puzzle.mirrored(d) if puzzle.is_flipped(puzzle.player()) else d]
	var b := puzzle.box_at(at.x, at.y + way.x, at.z + way.y)
	if b >= 0:  # it gives a little, and that is all
		jolt(b, 0.07, Vector2.ZERO)
		_glows[b] = 0.5
	var color := _box_color(b) if b >= 0 else _room_color(at.x)
	sparks.spray(at.x, Vector2(at.y, at.z) + Vector2.ONE * 0.5 + Vector2(way) * 0.5, -Vector2(way), 5, 0.1, 2.6, [color.lightened(0.25), color.darkened(0.2)])


func jolt(b: int, strength: float, lean := Vector2.ZERO) -> void:
	if calm or preview:
		return
	var j := Jolt.new()
	j.across = _across
	j.strength = strength
	j.lean = lean
	_jolts[b] = j
	queue_redraw()


## Push the whole view a little and let it swing back. Only for what is big and rare.
func kick(way: Vector2, cells: float) -> void:
	if calm or preview or zoom <= 0.0:
		return
	_kick = way * cells
	_kick_age = 0.0
	queue_redraw()


## No: the player looks left and right.
func shake_head() -> void:
	_no = 0.0 if calm else 1.0


## The player has just been set down here.
func greet() -> void:
	if _t < 1.0:
		return  # already on the way
	_across = false
	jolt(puzzle.player(), 0.16)


## Put a ring round a box, or round none.
func point_at(b: int) -> void:
	if b >= 0 and b != pointed and not calm:
		_ring_age = 0.0
	pointed = b
	queue_redraw()


## It is solved. `big` when that finishes something more than one puzzle.
func celebrate(big := false) -> void:
	_happy = 0.001
	queue_redraw()
	if calm:
		return
	sparks.hush()
	_party = 0.0
	_hops = 3 if big else 1
	_jolts.clear()
	var paints := _paints()
	var i := 0
	for goal: Vector3i in _covered:
		var wait := CROUCH + 0.07 * minf(i, 8.0)
		_closing[goal] = Vector2(-wait, 1.0)
		if i < 8:
			sparks.burst(goal.x, Vector2(goal.y, goal.z) + Vector2.ONE * 0.5, 7, 0.11, 3.4, paints, Sparks.Shape.CHIP, wait)
		i += 1
	var at := puzzle.pos[puzzle.player()]
	sparks.burst(at.x, Vector2(at.y, at.z) + Vector2.ONE * 0.5, 14, 0.14, 5.0, paints, Sparks.Shape.CHIP, CROUCH)
	sparks.ring(at.x, Vector2(at.y, at.z) + Vector2.ONE * 0.5, 0.9, 1.6, _shine(), CROUCH)
	if big:
		sparks.rain(64, paints)


## The colours to throw about: what the level is painted in.
func _paints() -> Array[Color]:
	var out: Array[Color] = [Palette.paint(scheme, "player").lightened(0.15), Palette.paint(scheme, "crate"), _shine()]
	out.push_back(Palette.paint(scheme, "A"))
	return out


## What light and shadow look like in this style, for what shines on any paint.
func _shine() -> Color:
	return Palette.BONE


func _glow() -> Color:
	return Palette.BONE


func _shade() -> Color:
	return Palette.INK


func _covered_now() -> Dictionary:
	var out := {}
	for r in puzzle.rooms.size():
		for goal in puzzle.rooms[r].goals:
			if puzzle.is_covered(r, goal):
				out[Vector3i(r, goal.cell.x, goal.cell.y)] = true
	return out


## How much of the puzzle is done, and how much there is to do.
func goals_done() -> Vector2i:
	var all := 0
	for room in puzzle.rooms:
		all += room.goals.size()
	return Vector2i(_covered.size(), all)


## The move has come to its end: everything lands.
func _arrive_all() -> void:
	var outcome := _outcome
	_outcome = null
	var now := _covered_now()
	fresh = 0
	for goal: Vector3i in now:
		if not _covered.has(goal):
			fresh += 1
			if not calm:
				_fill(goal, now.size())
	_covered = now
	if calm:
		return
	for b: int in _lands:
		jolt(b, _lands[b])
	_lands.clear()
	var at := puzzle.pos[puzzle.player()]
	var middle := Vector2(at.y, at.z) + Vector2.ONE * 0.5
	if outcome.infinite_exit or outcome.infinite_enter:
		sparks.burst(at.x, middle, 16, 0.2, 5.5, [Palette.STAR, _shine()], Sparks.Shape.STAR)
		sparks.ring(at.x, middle, 0.9, 2.4, Palette.STAR)
	elif outcome.possessed:
		_glows[puzzle.player()] = 1.0
		sparks.burst(at.x, middle, 8, 0.16, 3.0, [Palette.STAR], Sparks.Shape.STAR)
		sparks.ring(at.x, middle, 0.9, 0.7, _shine())
	elif outcome.entered or outcome.exited:
		sparks.burst(at.x, middle, 7, 0.1, 2.6, [_floor_color(at.x).lightened(0.35), _box_color(puzzle.player())])
	for travel in outcome.travels:
		if not travel.changed_room or travel.box == puzzle.player():
			continue
		var home := puzzle.box_of(puzzle.pos[travel.box].x)
		if home < 0 or puzzle.pos[home].x < 0 or puzzle.pos[home].x == puzzle.pos[travel.box].x:
			continue
		# Something has gone into a box: it gulps, and more so when it swallowed by itself.
		jolt(home, 0.24 if outcome.swallowed else 0.13)
		_glows[home] = 0.7 if outcome.swallowed else 0.35
		if outcome.swallowed:
			var mouth := puzzle.pos[home]
			sparks.burst(mouth.x, Vector2(mouth.y, mouth.z) + Vector2.ONE * 0.5, 10, 0.13, 3.6, [_box_color(travel.box), _box_color(home)])
			kick(_look, 0.045)


## A goal closes round what has come to it. The more of them are done, the more there is to see.
func _fill(goal: Vector3i, done: int) -> void:
	var b := puzzle.box_at(goal.x, goal.y, goal.z)
	var middle := Vector2(goal.y, goal.z) + Vector2.ONE * 0.5
	_closing[goal] = Vector2(0.0, 0.0)
	_glows[b] = 0.8
	sparks.burst(goal.x, middle, 6 + 2 * mini(done, 5), 0.11, 2.8 + 0.25 * mini(done, 5), [_box_color(b).lightened(0.2), _shine()])
	sparks.ring(goal.x, middle, 0.9, 0.5, _shine())
	var all := goals_done().y
	if all > 1 and done < all:
		sparks.say(goal.x, Vector2(goal.y + 0.5, goal.z), 0.42, "%d of %d" % [done, all])


## `frame` is the whole room the view was in, in the cells of the room it is in now.
func _start_animation(duration: float, frame: Vector3, turned: bool) -> void:
	if _cuts() or frame.z <= 0.0:
		_cam_from = _full_frame()
		_pad_from = margin_cells
		_room_from = Vector3.ZERO
	else:
		_cam_from = _to_view(_crop_in(frame, _was_in, turned))
		_pad_from = margin_cells * _cam_from.z / _crop(_was_in).z
		_room_from = _to_view(frame)
	if _cuts() and _was_in == puzzle.player_room():
		_room_from = Vector3(0, 0, puzzle.rooms[_was_in].size)
	_dim_from = _has_outside(_was_in)
	_was_in = puzzle.player_room()
	_duration = duration
	if duration > STEP_TIME:  # the view zooms
		_duration = STEP_TIME if _cuts() else duration / zoom
	_duration /= pace * hurry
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
	_ways.clear()
	_from.clear()
	_busy_rooms.clear()
	_gives.clear()
	_rewinding = false
	queue_redraw()
	if _outcome:
		_arrive_all()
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


func _has_outside(r: int) -> bool:
	return puzzle.box_of(r) >= 0 and puzzle.pos[puzzle.box_of(r)].x >= 0


func _is_outermost(r: int) -> bool:
	return puzzle.box_of(r) < 0


## Room `a` measured in the coordinates of room `b`, or z == 0 when unrelated, going by the
## shortest way through a room they are both in. `at` is a snapshot. In a loop there is more
## than one way: with `who`, only one that turns that box round as often as it has turned.
func _frame_between(a: int, b: int, at: Array[Vector3i], who := -1) -> Vector3:
	_climb_by = -1
	var out := _frame_by(-1, a, b, at, who)
	if out.z > 0.0 or who < 0:
		return out
	for twin in puzzle.boxes.size():  # it may have come in by a mirrored twin of the box room `a` is in
		if puzzle.boxes[twin].kind == Puzzle.Kind.TWIN and puzzle.boxes[twin].inner == a and at[twin].x >= 0:
			out = _frame_by(twin, a, b, at, who)
			if out.z > 0.0:
				_climb_by = twin
				break
	return out


func _frame_by(door: int, a: int, b: int, at: Array[Vector3i], who: int) -> Vector3:
	var out := Vector3.ZERO
	_climb_turned = false
	var from_a := _climb(a, at, door)
	var from_b := _climb(b, at)
	var least := 99
	var turns := who >= 0 and puzzle.boxes[who].turns()
	var has_turned: bool = turns and (at.back().x >> who & 1 == 1) != puzzle.is_flipped(who)
	for i in range(from_a.size() - 1, -1, -1):  # outwards first: in a loop both ways are as short
		for j in from_b.size():
			if from_a[i].room != from_b[j].room or i + j >= least or turns and (from_a[i].turned != from_b[j].turned) != has_turned:
				continue
			least = i + j
			var outer: Vector3 = from_a[i].rect
			var inner: Vector3 = from_b[j].rect
			var side := float(puzzle.rooms[b].size)
			var k := side / inner.z
			out = Vector3((outer.x - inner.x) * k, (outer.y - inner.y) * k, outer.z * k)
			if from_b[j].turned:
				out = _mirrored(out, side)
			_climb_turned = from_a[i].turned != from_b[j].turned
	return out


## Where room r lies in itself, in the room its box is in, in the room round that, and so on.
## With `door` it lies in that twin first.
func _climb(r: int, at: Array[Vector3i], door := -1) -> Array[Dictionary]:
	var rect := Vector3(0, 0, puzzle.rooms[r].size)
	var turned := false
	var out: Array[Dictionary] = []
	for i in 6:
		out.push_back({"room": r, "rect": rect, "turned": turned})
		var box := door if door >= 0 and i == 0 else puzzle.box_of(r)
		if box < 0 or at[box].x < 0:
			break
		var across := puzzle.rooms[r].size
		if at.back().x >> box & 1:
			rect = _mirrored(rect, across)
			turned = not turned
		rect = Vector3(at[box].y + rect.x / across, at[box].z + rect.y / across, rect.z / across)
		r = at[box].x
	return out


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
		for i in range(_chips.size() - 1, -1, -1):
			_chips[i].age += delta
			if _chips[i].age >= CHIP_TIME:
				_spare.push_back(_chips[i])
				_chips[i] = _chips[-1]
				_chips.pop_back()
		queue_redraw()
	_settle_down(delta)
	_blink_wait -= delta
	if _blink_wait <= 0.0 and not eyes:
		_blink_wait = 3.0
	elif _blink_wait <= 0.0:
		_blink = 0.13
		_blink_wait = randf_range(2.5, 6.0)
		_blinks += 1
		if _blinks % 3 == 0 and not calm and _happy == 0.0:
			_beat = 0.0
		queue_redraw()
	elif _blink > 0.0:
		_blink -= delta
		if _blink <= 0.0:
			queue_redraw()


## Everything that springs, glows or swings, one picture on.
func _settle_down(delta: float) -> void:
	if not _jolts.is_empty():
		for b: int in _jolts.keys():
			_jolts[b].age += delta
			if _jolts[b].age >= JOLT_TIME:
				_jolts.erase(b)
		queue_redraw()
	if not _glows.is_empty():
		for b: int in _glows.keys():
			_glows[b] -= delta / 0.3
			if _glows[b] <= 0.0:
				_glows.erase(b)
		queue_redraw()
	if not _closing.is_empty():
		for goal: Vector3i in _closing.keys():
			_closing[goal].x += delta
			if _closing[goal].x >= COVER_TIME:
				_closing.erase(goal)
		queue_redraw()
	if _kick_age < KICK_TIME:
		_kick_age += delta
		queue_redraw()
	if _party < INF:
		var was := _party
		_party += delta
		if _party >= CROUCH + HOP * _hops:
			_party = INF
			_across = false
			jolt(puzzle.player(), 0.18)
		elif was >= CROUCH and int((was - CROUCH) / HOP) != int((_party - CROUCH) / HOP):
			Sound.play("step", -12.0)
		queue_redraw()
	if _beat < BEAT_TIME:
		_beat += delta
		queue_redraw()
	if _ring_age < 1.0 and pointed >= 0:
		_ring_age += delta
		queue_redraw()
	if _no > 0.0:
		_no = maxf(0.0, _no - delta / 0.6)
		_look = Vector2(sin(_no * TAU * 2.0) * 1.6, 0.0) if _no > 0.0 else Vector2.ZERO
		queue_redraw()


## Once out and back over and back again, getting smaller. Starts and ends at nothing.
static func _spring(t: float) -> float:
	return sin(t * PI * 3.0) * exp(-t * 2.6)


## How a box is squashed, stretched or lifted right now.
func _bend_of(b: int, rect: Rect2) -> Transform2D:
	var side := rect.size.x
	var squash := 0.0
	var across := _across
	var foot := rect.get_center()
	var lift := 0.0
	if _t < 1.0 and _gives.has(b):
		squash = _gives[b] * sin(PI * _t)
	elif _jolts.has(b):
		var j: Jolt = _jolts[b]
		across = j.across
		squash = j.strength * _spring(j.age / JOLT_TIME)
		foot += j.lean * side * 0.5
	if puzzle.is_controlled(b):
		if _party < INF:
			across = false
			foot = Vector2(rect.get_center().x, rect.end.y)
			if _party < CROUCH:
				squash = 0.16 * sin(_party / CROUCH * PI * 0.5)
			else:
				var x := fposmod(_party - CROUCH, HOP) / HOP
				lift = sin(PI * x) * 0.3 * side
				squash = 0.16 * cos(minf(x * 4.0, 1.0) * PI * 0.5) - 0.1 * sin(PI * x)
		elif _beat < BEAT_TIME and squash == 0.0:
			across = false
			foot = Vector2(rect.get_center().x, rect.end.y)
			squash = -0.035 * sin(PI * _beat / BEAT_TIME)
	if squash == 0.0 and lift == 0.0:
		return Transform2D.IDENTITY
	var k := Vector2(1.0 - squash, 1.0 + squash * 0.6) if across else Vector2(1.0 + squash * 0.6, 1.0 - squash)
	return Transform2D(0.0, k, 0.0, foot - foot * k - Vector2(0, lift))


## The mark of a fast move: a streak of paint from where it was a moment ago.
func _draw_smear(b: int, at: Vector3, origin: Vector2, cell: float, mirror: bool, color: Color) -> void:
	var from: Vector3 = _from[b]
	var to := puzzle.pos[b]
	if absf(from.z - 1.0) > 0.001 or absf(from.x - to.y) > 0.001 and absf(from.y - to.z) > 0.001:
		return
	var late := from.lerp(Vector3(to.y, to.z, 1.0), _ease(maxf(0.0, _t - SMEAR)))
	if mirror:
		late = _mirrored(late, puzzle.rooms[to.x].size)
	var streak := Rect2(late.x, late.y, 1, 1).merge(Rect2(at.x, at.y, 1, 1)).grow(-0.1)
	_round(Rect2(origin + streak.position * cell, streak.size * cell), Color(color, 0.45 * (1.0 - _t)), cell * 0.2)


# ---- drawing --------------------------------------------------------------------

func _focus() -> Rect2:
	return focus if focus.has_area() else Rect2(Vector2.ZERO, size)


func _draw() -> void:
	if puzzle == null:
		return
	if apart and not preview:
		_draw_apart()
		_draw_flash()
		return
	var stage := _focus()
	var room := puzzle.player_room()
	var rest := _full_frame()
	var k := _ease(_t) if _t < 1.0 else 1.0
	var cam := rest if preview else _padded(rest, margin_cells)
	if _t < 1.0 and not preview:
		var from := _padded(_cam_from, _pad_from)
		var side := from.z * pow(cam.z / from.z, k)
		var along := k if is_equal_approx(cam.z, from.z) else (side - from.z) / (cam.z - from.z)
		cam = Vector3(lerpf(from.x, cam.x, along), lerpf(from.y, cam.y, along), side)
	var cell := minf(stage.size.x, stage.size.y) / cam.z
	var center := Vector2(cam.x + cam.z * 0.5, cam.y + cam.z * 0.5)
	var origin := stage.get_center() - center * cell
	if _kick_age < KICK_TIME:
		origin += _kick * cell * _spring(_kick_age / KICK_TIME)
	_rooms_at.clear()

	# Climb outwards until the view is covered or nothing is outside.
	var mirror := puzzle.is_flipped(puzzle.player())
	var top := room
	var top_origin := origin
	var top_cell := cell
	var by_twin := not _ways.is_empty() and _t < TWIN_TIME
	_player_depth = 0
	_door = _ways[0] if by_twin else puzzle.box_of(room)
	if not preview:
		var endless := true
		for i in MAX_CLIMB:
			var span := puzzle.rooms[top].size * top_cell
			if top_origin.x <= 0 and top_origin.y <= 0 and top_origin.x + span >= size.x and top_origin.y + span >= size.y:
				endless = false
				break
			var b := _door
			if b < 0 or puzzle.pos[b].x < 0:
				endless = false
				break
			mirror = mirror != puzzle.is_flipped(b)
			_door = _ways[i + 1] if by_twin and i + 1 < _ways.size() else puzzle.box_of(puzzle.pos[b].x)
			if _t < 1.0 and not _ways.has(b):
				_door = _doors.get(b, _door)
			var rect := _box_rect(b, mirror)
			var outer_cell := top_cell * puzzle.rooms[top].size / rect.z
			top_origin -= Vector2(rect.x, rect.y) * outer_cell
			top_cell = outer_cell
			top = puzzle.pos[b].x
			_player_depth += 1
		# A box standing in its own doorway has no outside to climb to: show the void.
		var night := endless or puzzle.rooms[top].hidden
		draw_rect(Rect2(Vector2.ZERO, size), Palette.NIGHT if night else _outside_color())
		if night:
			_draw_stars(Rect2(Vector2.ZERO, size), 60, 1.0)
		else:
			_draw_offcuts()
	_draw_room(top, top_origin, top_cell, 0, mirror)
	_rooms_at[room] = Vector4(origin.x, origin.y, cell, puzzle.rooms[room].size if puzzle.is_flipped(puzzle.player()) else 0)
	if _t < 1.0 and _dim_from and _room_from.z > 0.0:
		_dim_outside(Rect2(origin + Vector2(_room_from.x, _room_from.y) * cell, Vector2.ONE * _room_from.z * cell), DIM * (1.0 - k))
	if top != room or top_cell != cell:
		var shade := DIM * k
		if not _ways.is_empty():
			# The room lies in the box itself, not in the twin that led there. What is outside
			# goes dark for a moment, and is somewhere else when the light comes back.
			shade = smoothstep(0.15, TWIN_TIME, _t) if by_twin else lerpf(1.0, DIM, smoothstep(TWIN_TIME, 1.0, _t))
		_dim_outside(Rect2(origin, Vector2.ONE * puzzle.rooms[room].size * cell), shade)
	_draw_flash()


func _draw_flash() -> void:
	if _flash > 0.0 and not calm:
		var c := _flash_color
		c.a = _flash * _flash
		draw_rect(Rect2(Vector2.ZERO, size), c)
		_draw_stars(Rect2(Vector2.ZERO, size), 40, _flash)


## Every room by itself, side by side. Nothing zooms, and a box that holds itself is only as
## deep as it is drawn. The room the player is in has a pale edge, and the others step back.
func _draw_apart() -> void:
	_rooms_at.clear()
	_ways.clear()
	_player_depth = 0
	draw_rect(Rect2(Vector2.ZERO, size), _outside_color())
	_draw_offcuts()
	var here := puzzle.player_room()
	var turned := _turned_rooms()
	var shown: Array[int] = []
	for r in puzzle.rooms.size():
		if not puzzle.rooms[r].hidden or puzzle.pos.any(func(at: Vector3i) -> bool: return at.x == r):
			shown.push_back(r)
	var slots := _slots(shown.size(), (between if between.has_area() and shown.size() > 1 else _focus()).grow(-10.0))
	for i in shown.size():
		var r := shown[i]
		var mirror: bool = turned.get(r, false)
		var crop := _mirrored(_crop(r), puzzle.rooms[r].size) if mirror else _crop(r)
		var cell := minf(slots[i].size.x, slots[i].size.y) / (crop.z + 0.5)
		var origin := slots[i].get_center() - Vector2(crop.x + crop.z * 0.5, crop.y + crop.z * 0.5) * cell
		var sheet := Rect2(origin + Vector2(crop.x, crop.y) * cell, Vector2.ONE * crop.z * cell)
		if puzzle.rooms[r].hidden:
			draw_rect(sheet, Palette.NIGHT)
			_draw_stars(sheet, 30, 1.0)
		_door = puzzle.box_of(r)
		_draw_room(r, origin, cell, 0, mirror)
		_rooms_at[r] = Vector4(origin.x, origin.y, cell, puzzle.rooms[r].size if mirror else 0)
		if shown.size() == 1:
			return
		if r == here:
			draw_rect(sheet.grow(cell * 0.12), _shine(), false, maxf(2.0, cell * 0.07))
		else:
			draw_rect(sheet, Color(Color.BLACK, DIM * 1.6))


## Which rooms are seen in a mirror, going out and in from the one the player is in.
func _turned_rooms() -> Dictionary:
	var r := puzzle.player_room()
	var out := {r: puzzle.is_flipped(puzzle.player())}
	while true:
		var b := puzzle.box_of(r)
		if b < 0 or puzzle.pos[b].x < 0 or out.has(puzzle.pos[b].x):
			break
		out[puzzle.pos[b].x] = out[r] != puzzle.is_flipped(b)
		r = puzzle.pos[b].x
	var found := true
	while found:
		found = false
		for i in puzzle.rooms.size():
			var b := puzzle.box_of(i)
			if not out.has(i) and b >= 0 and out.has(puzzle.pos[b].x):
				out[i] = out[puzzle.pos[b].x] != puzzle.is_flipped(b)
				found = true
	return out


## As many squares as are wanted, as big as they can be, in rows.
static func _slots(n: int, area: Rect2) -> Array[Rect2]:
	var columns := 1
	var best := 0.0
	for c in range(1, n + 1):
		var side := minf(area.size.x / c, area.size.y / ceili(float(n) / c))
		if side > best + 0.5:
			best = side
			columns = c
	var rows := ceili(float(n) / columns)
	var out: Array[Rect2] = []
	for i in n:
		var row := i / columns
		var in_row := mini(columns, n - row * columns)
		var middle := area.get_center() + Vector2(i % columns - (in_row - 1) * 0.5, row - (rows - 1) * 0.5) * best
		out.push_back(Rect2(middle - Vector2.ONE * best * 0.5, Vector2.ONE * best))
	return out


## Square offcuts lying about on the table.
func _draw_offcuts() -> void:
	var color := Palette.deep(_room_color(0), 0.17)
	for i in 70:
		var at := Vector2(fposmod(i * 0.61803 + 0.21, 1.0), fposmod(i * i * 0.3247 + i * 0.43, 1.0)) * size
		var side := size.y * (0.006 + 0.016 * fposmod(i * 0.377, 1.0))
		draw_rect(Rect2(at, Vector2(side, side)), color)


## Everything beyond the current room steps back a little.
func _dim_outside(inside: Rect2, how_much: float) -> void:
	var shade := Color(Color.BLACK, how_much)
	var a := inside.position.clamp(Vector2.ZERO, size)
	var b := inside.end.clamp(Vector2.ZERO, size)
	draw_rect(Rect2(0, 0, size.x, a.y), shade)
	draw_rect(Rect2(0, b.y, size.x, size.y - b.y), shade)
	draw_rect(Rect2(0, a.y, a.x, b.y - a.y), shade)
	draw_rect(Rect2(b.x, a.y, size.x - b.x, b.y - a.y), shade)


static func _padded(rect: Vector3, pad: float) -> Vector3:
	return Vector3(rect.x - pad, rect.y - pad, rect.z + pad * 2.0)


func _ease(t: float) -> float:
	return 1.0 - pow(1.0 - t, 2.4)


## Where a box is right now, in its room's cells, or in the same room mirrored.
func _box_rect(b: int, mirror: bool) -> Vector3:
	var at := puzzle.pos[b]
	var rect := Vector3(at.y, at.z, 1.0)
	if _t < 1.0 and _from.has(b):
		var k := _ease(_t)
		if _doors.has(b) and _doors[b] != _door:
			# A room with a twin is seen twice, but a box comes in by one of the two. In the
			# other it swells up where it will be.
			rect = Vector3(at.y + 0.5 - k * 0.5, at.z + 0.5 - k * 0.5, k)
		else:
			rect = (_from[b] as Vector3).lerp(rect, k)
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
	if sparks and (not _rooms_at.has(r) or _rooms_at[r].z < cell):
		_rooms_at[r] = Vector4(origin.x, origin.y, cell, n if mirror else 0)
	var color := _room_color(r)
	if n * cell < MIN_ROOM_PX or depth > MAX_DEPTH:
		draw_rect(full, color)
		return

	var night := room.name in ["v", "w"]
	var tray := _is_outermost(r)
	if not night:
		_draw_floor(room, _floor_color(r), origin, cell, tray)
		_draw_markings(r, origin, cell)
		if grid and cell >= 7.0:
			_draw_grid(room, origin, cell)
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
		if _t < 1.0 and (_from.has(b) or (puzzle.boxes[b].inner >= 0 and _busy_rooms.has(puzzle.boxes[b].inner))) or _party < INF and puzzle.is_controlled(b):
			moving.push_back(b)
		else:
			_draw_box(b, _box_rect(b, mirror), origin, cell, depth, mirror)
	if moving.size() > 1:  # what comes out of a box starts out small, and on top of it
		moving.sort_custom(func(a: int, b: int) -> bool:
			if _ways.has(a) != _ways.has(b):
				return _ways.has(b)  # the twin the player is going into, or its neighbour would hide them
			var from_a: float = _from[a].z if _from.has(a) else 1.0
			var from_b: float = _from[b].z if _from.has(b) else 1.0
			return from_a > from_b if from_a != from_b else a < b)
	for b in moving:
		_draw_box(b, _box_rect(b, mirror), origin, cell, depth, mirror)
	if n == 1 and not tray:
		_draw_corners(full, color)
	if pointed >= 0 and puzzle.pos[pointed].x == r and (depth == _player_depth or depth == _player_depth - 1):
		_draw_ring(_box_rect(pointed, mirror), origin, cell)
	for i in room.goals.size():
		if puzzle.is_covered(r, puzzle.rooms[r].goals[i]) and not _just_came(r, puzzle.rooms[r].goals[i].cell):
			var goal := Vector3i(r, puzzle.rooms[r].goals[i].cell.x, puzzle.rooms[r].goals[i].cell.y)
			_draw_covered(origin + Vector2(room.goals[i].cell) * cell, cell, _closing_by(goal) * cell)


func _just_came(r: int, cell: Vector2i) -> bool:
	return _t < 1.0 and _from.has(puzzle.pos.find(Vector3i(r, cell.x, cell.y)))


## How far, in cells, the mark of a covered goal stands out from its place.
func _closing_by(goal: Vector3i) -> float:
	if not _closing.has(goal) or _closing[goal].x < 0.0:
		return 0.0
	var t: float = _closing[goal].x / COVER_TIME
	if _closing[goal].y > 0.0:
		return sin(t * PI) * 0.11
	var back := t - 1.0
	return -0.26 * (back * back * (2.7 * back + 1.7))  # from far out, a little too tight, and back


## Light on dark, so it shows on every paint and in every style.
func _draw_ring(at: Vector3, origin: Vector2, cell: float) -> void:
	var rect := Rect2(origin + Vector2(at.x, at.y) * cell, Vector2.ONE * cell * at.z)
	if _ring_age < 1.0:  # closes in on the box, and swells once more: this one
		rect = rect.grow(rect.size.x * (0.5 * pow(1.0 - minf(_ring_age / 0.28, 1.0), 2.0) + 0.05 * maxf(0.0, sin((_ring_age - 0.28) / 0.72 * TAU))))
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


## Lines round every cell that can be stood on.
func _draw_grid(room: Puzzle.Room, origin: Vector2, cell: float) -> void:
	var line := Color(_shine(), 0.3)
	var wide := maxf(1.0, cell * 0.022)
	for y in room.size:
		for x in room.size:
			if not room.is_wall(x, y):
				draw_rect(Rect2(origin + Vector2(x, y) * cell, Vector2(cell, cell)), line, false, wide)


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
	if not _seen_from_outside(side):  # from inside, the whole room would wobble
		_draw_body(b, rect, color, depth, mirror)
		return
	if _t < 1.0 and not calm and _from.has(b) and (_rewinding or puzzle.is_controlled(b)):
		_draw_smear(b, at, origin, cell, mirror, color)
	_round(rect.grow_individual(-side * 0.02, -side * 0.5, -side * 0.02, side * 0.05), Color(Color.BLACK, 0.26), side * 0.16)
	var bend := _bend_of(b, rect) if sparks else Transform2D.IDENTITY
	if bend == Transform2D.IDENTITY:
		_draw_body(b, rect, color, depth, mirror)
	else:
		var outer := _bend
		_bend = outer * bend
		draw_set_transform_matrix(_bend)
		_draw_body(b, rect, color, depth, mirror)
		_bend = outer
		draw_set_transform_matrix(_bend)
	if _glows.has(b):
		_round(rect.grow(-side * 0.03), Color(_glow(), 0.6 * _glows[b]), side * 0.17)


func _draw_body(b: int, rect: Rect2, color: Color, depth: int, mirror: bool) -> void:
	var box := puzzle.boxes[b]
	var side := rect.size.x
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
	return side < minf(_focus().size.x, _focus().size.y) * 0.5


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
	var outer_door := _door
	_door = b
	_draw_room(box.inner, rect.position, s / n, depth + 1, mirror != puzzle.is_flipped(b))
	_door = outer_door
	# Rims scale with the box, so on one far bigger than the view they would hide everything.
	if s < 14.0 or s > maxf(size.x, size.y) * 1.5:
		return
	if box.kind == Puzzle.Kind.TWIN:
		# A twin is a second door into the same room: same inside, paler, double rim.
		var veil := 0.3
		var rim := 1.0
		if not _ways.is_empty() and b == _ways[0] and depth == _player_depth - 1:
			veil *= 1.0 - smoothstep(0.0, TWIN_TIME, _t)  # the player is on the way in
		if b == _left_by and _rewinding and depth == 0:
			rim = smoothstep(0.0, TWIN_TIME, _t)  # and here on the way back out
		draw_rect(rect, Color(Palette.BONE, veil * rim))
		draw_rect(rect.grow(-s * 0.05), Color(color, color.a * rim), false, s * 0.03)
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


## Where the eyes look.
func _gaze() -> Vector2:
	return _look if eyes else Vector2.ZERO


func _draw_eye(at: Vector2, radius: float, awake: bool) -> void:
	draw_circle(at, radius * 1.22, Palette.INK, true, -1.0, true)
	draw_circle(at, radius, Palette.BONE, true, -1.0, true)
	if awake:
		draw_circle(at + _gaze() * radius * 0.35, radius * 0.5, Palette.INK, true, -1.0, true)
	else:
		draw_circle(at, radius * 0.66, Palette.INK, true, -1.0, true)


func _draw_face(rect: Rect2) -> void:
	var s := rect.size.x
	var c := rect.position + Vector2(s * 0.5, s * 0.44) + _gaze() * s * 0.07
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
				draw_circle(eye + _gaze() * s * 0.03 + Vector2(0, s * 0.02), s * 0.04, Palette.INK, true, -1.0, true)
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
	if _beat < BEAT_TIME:  # the places that are still empty breathe with the player
		rect = rect.grow(sin(PI * _beat / BEAT_TIME) * cell * 0.035)
	_round(rect, color, cell * 0.14)
	_round(rect.grow(-cell * 0.075), ground.lerp(color, 0.16), cell * 0.08)
	if cell < 12.0:
		return
	if goal.type == "@":
		for side in [-1.0, 1.0]:
			_round(Rect2(at + Vector2(0.5 + 0.15 * side - 0.05, 0.36) * cell, Vector2(0.1, 0.2) * cell), color, cell * 0.05)
		_round(Rect2(at + Vector2(0.42, 0.65) * cell, Vector2(0.16, 0.04) * cell), color, cell * 0.02)


## `out` is how far its mark stands out while it closes.
func _draw_covered(at: Vector2, cell: float, out: float) -> void:
	if cell < 8.0 or not _seen_from_outside(cell):
		return
	_style.draw_center = false
	_style.border_color = Palette.BONE
	_style.set_border_width_all(maxi(1, int(cell * 0.055)))
	_block(Rect2(at, Vector2(cell, cell)).grow(-cell * 0.05 + out), Palette.BONE, cell * 0.15, cell * 0.15, cell * 0.15, cell * 0.15)
	_style.set_border_width_all(0)
	_style.draw_center = true


func _draw_stars(area: Rect2, count: int, alpha: float) -> void:
	for i in count:
		# Fixed pseudo-random spread, so stars hold still between frames.
		var x := fposmod(i * 0.61803 + 0.13, 1.0)
		var y := fposmod(i * i * 0.3247 + i * 0.19, 1.0)
		var s := area.size.x * (0.0022 + 0.003 * fposmod(i * 0.377, 1.0))
		draw_circle(area.position + Vector2(x, y) * area.size, maxf(s, 0.7), Color(Palette.STAR, alpha * (0.35 + 0.6 * fposmod(i * 0.271, 1.0))))
