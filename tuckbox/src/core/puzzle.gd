class_name Puzzle
extends RefCounted
## The rules of Boxwards, with no drawing and no input.
## tools/levelsmith/engine.hpp holds the same rules in C++ for the level search.
## tests/run_tests.gd replays random play through both and compares every state.

enum Kind { PLAYER, CRATE, ROOM, TWIN, INF, EPS, WALL }

const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const DIR_NAMES := "urdl"
const NOWHERE := Vector3i(-1, 0, 0)
const MAX_BOXES := 22
const DEGREES := 3  # endless loops inside endless loops, at most
const LOOPS := 8  # endless loops in one step, at most


class Room:
	var name: String
	var size: int
	var area: Rect2i  # the part that is the room. A long box is padded out to a square
	var walls: PackedByteArray
	var hidden := false
	var goals: Array[Goal] = []

	func is_wall(x: int, y: int) -> bool:
		return walls[y * size + x] != 0


class Goal:
	var cell: Vector2i
	var type: String  # "@" the player, "*" any other box


class Box:
	var kind: Kind
	var name: String
	var inner := -1  # room you land in when entering, -1 when it has none
	var ref := -1  # room whose paradox this box resolves
	var fixed := false  # part of the map: never moves
	var eyes := false  # a player stuck against it takes it over
	var degree := 1  # INF, EPS: how many endless loops deep

	## Whether being mirrored makes any difference to it.
	func turns() -> bool:
		return kind != Kind.CRATE and kind != Kind.INF and kind != Kind.WALL


## One box's journey during a move. from_rect is where the box started, written
## in the coordinates of the room it ended in: Vector3(x, y, size in cells).
class Travel:
	var box: int
	var from_rect: Vector3
	var frame: Vector3  # the old room's whole floor, in the new room's coordinates
	var changed_room := false
	var jumped := false  # went through a paradox, so there is no continuous zoom
	var turned := false  # came out mirrored compared with the old room
	var from_room: int
	var into: PackedInt32Array  # the boxes it went into on the way, outermost first


## What one step did, for animation and sound.
class Outcome:
	var travels: Array[Travel] = []
	var pushed := false
	var entered := false
	var exited := false
	var swallowed := false
	var infinite_exit := false
	var infinite_enter := false
	var possessed := false

	func copy() -> Outcome:
		var out := Outcome.new()
		out.travels = travels.duplicate()
		for flag in ["pushed", "entered", "exited", "swallowed", "infinite_exit", "infinite_enter", "possessed"]:
			out.set(flag, get(flag))
		return out


var id := ""
var rooms: Array[Room] = []
var boxes: Array[Box] = []
var pos: Array[Vector3i] = []  # per box: room, x, y
var flips := 0  # one bit per box: mirrored left to right
var who := PackedInt32Array([0, -1])  # the boxes the player is in charge of
var solution := ""
var enter_first := false  # the three appendix rules
var extrude := false
var inner_push := false

var _box_of: PackedInt32Array
var _inf_of := {}  # Vector2i(room, degree) -> box
var _eps_of := {}
var _spawn := {}  # box -> where a paradox makes it appear
var _start: Array[Vector3i] = []
var _history: Array = []
var _skipped := 0  # moves made before a half-played level was picked up again
var _future: Array = []
var _chain: PackedInt32Array
var _outcome: Outcome
var _active := 0  # which player is moving
var _moved := 0  # one bit per box that has moved this step
var _pinned := false  # the first pusher is not leaving its cell


static func mirrored(d: int) -> int:
	return 4 - d if d & 1 else d


## The box the view follows.
func player() -> int:
	return who[0]


## True after an endless loop has thrown the player out of the world.
func in_void() -> bool:
	return rooms[player_room()].hidden


func player_room() -> int:
	return pos[who[0]].x


func is_flipped(b: int) -> bool:
	return flips >> b & 1 == 1


func is_controlled(b: int) -> bool:
	return who[0] == b or who[1] == b


## Everything that changes during play: where each box is, then one entry for the
## mirrored boxes and the boxes the player is in charge of.
func snapshot() -> Array[Vector3i]:
	var out := pos.duplicate()
	out.push_back(Vector3i(flips, who[0], who[1]))
	return out


func _restore(shot: Array[Vector3i]) -> void:
	var last := shot.size() - 1
	flips = shot[last].x
	who = PackedInt32Array([shot[last].y, shot[last].z])
	pos = shot.slice(0, last)


## The box that room r's exits lead out of, or -1.
func box_of(r: int) -> int:
	return _box_of[r]


func box_at(r: int, x: int, y: int) -> int:
	return pos.find(Vector3i(r, x, y))


## Face goals want a box the player is in charge of. Plain goals take any other box.
func matches(b: int, type: String) -> bool:
	return boxes[b].kind != Kind.WALL and is_controlled(b) == (type == "@")


func is_covered(r: int, goal: Goal) -> bool:
	var b := box_at(r, goal.cell.x, goal.cell.y)
	return b >= 0 and matches(b, goal.type)


func covered_count() -> int:
	var n := 0
	for r in rooms.size():
		for goal in rooms[r].goals:
			if is_covered(r, goal):
				n += 1
	return n


func is_solved() -> bool:
	for r in rooms.size():
		for goal in rooms[r].goals:
			if not is_covered(r, goal):
				return false
	return true


func can_undo() -> bool:
	return not _history.is_empty()


func can_redo() -> bool:
	return not _future.is_empty()


## How many moves it took to get here from the start, not counting what a restart threw away.
func move_count() -> int:
	var from := begun_at()
	var moves := _history.size() - from
	return moves + _skipped if from == 0 and moves > 0 else moves


## How many places are remembered from before it last stood at the start.
func begun_at() -> int:
	return _history.size() if snapshot() == _start else maxi(_history.rfind(_start), 0)


func undo() -> bool:
	if _history.is_empty():
		return false
	_future.push_back(snapshot())
	_restore(_history.pop_back())
	return true


func redo() -> bool:
	if _future.is_empty():
		return false
	_history.push_back(snapshot())
	_restore(_future.pop_back())
	return true


## Restart counts as a move, so an accidental tap can be undone.
func restart() -> bool:
	if snapshot() == _start:
		return false
	_history.push_back(snapshot())
	_future.clear()
	_restore(_start)
	return true


## Try to move. Returns null when nothing can. Two players move in turn, and one that
## the first already carried along stays put.
func step(d: int) -> Outcome:
	var before := snapshot()
	var any := false
	_outcome = Outcome.new()
	_moved = 0
	for c in 2:
		var e := who[c]
		if e < 0 or _moved >> e & 1:
			continue
		_active = c
		_chain = PackedInt32Array()
		_pinned = false
		var turn := snapshot()
		var said := _outcome.copy()
		if _move(e, mirrored(d) if is_flipped(e) else d):
			any = true
		else:
			_restore(turn)
			_outcome = said
	if not any:
		return null
	_history.push_back(before)
	_future.clear()
	return _outcome


# ---- resolution ---------------------------------------------------------------
# At each cell the mover tries, in this order: push what is there, enter it, swallow
# it, take it over. Boxes move on the way back up, once the far end of the chain has
# found room. A failed try is put back by whoever goes on to try something else.

enum { STUCK, MOVED, SHOVED }  # SHOVED: the room gave way, the movers stay where they are


class _Trip:
	var to: Vector3i
	var d := 0  # direction, in the room the trip has reached
	var along_a := 1  # how far along the side it is, as an exact fraction
	var along_b := 2
	var flip := false
	var looped := false
	var outer := -1  # the last box climbed out of
	var rect: Vector3
	var frame: Vector3
	var visited: Array[Vector4i] = []  # room, direction, along
	var loops := PackedInt32Array()  # the rooms each endless way in came back to
	var into := PackedInt32Array()  # the boxes it went into
	var changed := false
	var jumped := false

	func copy() -> _Trip:
		var trip := _Trip.new()
		for field in ["to", "d", "along_a", "along_b", "flip", "looped", "outer", "rect", "frame", "changed", "jumped"]:
			trip.set(field, get(field))
		trip.visited = visited.duplicate()
		trip.loops = loops.duplicate()
		trip.into = into.duplicate()
		return trip

	## Going through the side of a mirrored box swaps left and right.
	func turn() -> void:
		flip = not flip
		if d & 1:
			d = Puzzle.mirrored(d)
		else:
			along_a = along_b - along_a

	func has_been(room: int) -> bool:
		for v in visited:
			if v.x == room and v.y == d and v.z * along_b == along_a * v.w:
				return true
		return false


func _move(e: int, d: int) -> int:
	if boxes[e].fixed or boxes[e].kind == Kind.WALL and not _chain.is_empty():
		return STUCK
	var before := snapshot()
	var said := _outcome.copy()
	_chain.push_back(e)
	var trip := _Trip.new()
	trip.d = d
	trip.rect = Vector3(pos[e].y, pos[e].z, 1.0)
	trip.frame = Vector3(0, 0, rooms[pos[e].x].size)
	var did := _into(e, trip) if _leave(e, trip) else STUCK
	if did == STUCK:
		_outcome = said
		if extrude and trip.outer >= 0 and not trip.looped:
			_restore(before)
			did = _extrude(e, trip)
	_chain.resize(_chain.size() - 1)
	return did


## Work out which cell the step leads to, climbing out through as many boxes as needed.
func _leave(e: int, trip: _Trip) -> bool:
	var at := pos[e]
	var climbed := PackedInt32Array()
	var loops := PackedInt32Array()
	while true:
		var area := rooms[at.x].area
		var to := at + Vector3i(0, DIRS[trip.d].x, DIRS[trip.d].y)
		if area.has_point(Vector2i(to.y, to.z)):
			trip.to = to
			_outcome.exited = _outcome.exited or trip.changed
			return true
		var b := -1
		if climbed.has(at.x):
			# Climbing out came back to a room it has left: the endless way out of that room.
			b = _way_out_of_loop(_inf_of, at.x, loops)
			if b < 0:
				return false
			climbed.clear()
			trip.along_a = 1
			trip.along_b = 2
			trip.looped = true
			trip.jumped = true
			_outcome.infinite_exit = true
			trip.rect = Vector3(pos[b].y + 0.35, pos[b].z + 0.35, 0.3)
			trip.frame = Vector3(pos[b].y, pos[b].z, 1.0)
		else:
			climbed.push_back(at.x)
			b = _box_of[at.x]
			if b < 0 or pos[b].x < 0:
				return false
			trip.along_a += (at.z - area.position.y if trip.d & 1 else at.y - area.position.x) * trip.along_b
			trip.along_b *= area.size.y if trip.d & 1 else area.size.x
			trip.rect = _outward(trip.rect, b, rooms[at.x].size)
			trip.frame = _outward(trip.frame, b, rooms[at.x].size)
			if is_flipped(b):
				trip.turn()
			trip.outer = b
		trip.changed = true
		at = pos[b]
	return false


## The box an endless loop through room r leads to. Each time one step comes back to the
## same room it goes one degree further.
func _way_out_of_loop(known: Dictionary, r: int, loops: PackedInt32Array) -> int:
	if loops.size() >= LOOPS:
		return -1
	loops.push_back(r)
	var b: int = known.get(Vector2i(r, loops.count(r)), -1)
	if b >= 0 and pos[b].x < 0:
		pos[b] = _spawn[b]
	return b


func _into(e: int, trip: _Trip) -> int:
	var t := trip.to
	if rooms[t.x].is_wall(t.y, t.z):
		return _shove(e, trip)
	var o := pos.find(t)
	if o < 0:
		_place(e, trip)
		return MOVED
	if o == e:
		return STUCK
	if _chain.has(o):
		if o != _chain[0] or _pinned:
			return STUCK
		_place(e, trip)  # the first pusher is on its way out of this cell
		return MOVED

	var before := snapshot()
	var said := _outcome.copy()
	for attempt: Callable in [_enter_it, _swallow, _push] if enter_first else [_push, _enter_it, _swallow]:
		var did: int = attempt.call(e, o, trip)
		if did != STUCK:
			return did
		_restore(before)
		_outcome = said.copy()
	if _chain.size() == 1 and boxes[o].eyes and not is_controlled(o):
		who[_active] = o
		_outcome.possessed = true
		return MOVED
	return STUCK


func _push(e: int, o: int, trip: _Trip) -> int:
	var did := _move(o, trip.d)
	if did == MOVED:
		_place(e, trip)
	return did


func _enter_it(e: int, o: int, trip: _Trip) -> int:
	var did := _enter(e, o, Vector3(trip.to.y, trip.to.z, 1.0), trip.copy())
	if did == MOVED:
		_outcome.entered = true
	return did


## Box e goes into box o, which sits at `at` in the room that trip is in.
func _enter(e: int, o: int, at: Vector3, trip: _Trip) -> int:
	var inner := boxes[o].inner
	if inner < 0:
		return STUCK
	trip.rect = _inward(trip.rect, at, rooms[inner].size, is_flipped(o))
	trip.frame = _inward(trip.frame, at, rooms[inner].size, is_flipped(o))
	trip.into.push_back(o)
	if is_flipped(o):
		trip.turn()
	if trip.has_been(inner):
		# The way in leads back to a doorway it has been through: the endless way into that room.
		var b := _way_out_of_loop(_eps_of, inner, trip.loops)
		if b < 0:
			return STUCK
		inner = boxes[b].inner
		_outcome.infinite_enter = true
		trip.jumped = true
		trip.visited.clear()
		trip.along_a = 1
		trip.along_b = 2
	if trip.visited.size() >= 24:
		return STUCK
	trip.visited.push_back(Vector4i(inner, trip.d, trip.along_a, trip.along_b))
	var size := rooms[inner].size
	var area := rooms[inner].area
	var side := area.size.y if trip.d & 1 else area.size.x
	var i := mini(trip.along_a * side / trip.along_b, side - 1)
	trip.along_a = trip.along_a * side - i * trip.along_b
	var far := area.size - Vector2i.ONE
	var cell: Vector2i = area.position + ([Vector2i(i, far.y), Vector2i(0, i), Vector2i(i, 0), Vector2i(far.x, i)][trip.d] as Vector2i)
	if trip.jumped:
		trip.rect = Vector3(cell.x - DIRS[trip.d].x, cell.y - DIRS[trip.d].y, 1.0)
		trip.frame = Vector3(-size, -size, size * 3.0)
	trip.changed = true
	trip.to = Vector3i(inner, cell.x, cell.y)
	return _into(e, trip)


## Box e is stuck against o, so o goes into e instead, through the side that touches it.
func _swallow(e: int, o: int, trip: _Trip) -> int:
	if boxes[e].inner < 0 or boxes[o].kind == Kind.WALL:
		return STUCK
	if trip.flip:
		flips ^= 1 << e
	var other := _Trip.new()
	other.d = (trip.d + 2) % 4
	other.rect = Vector3(pos[o].y, pos[o].z, 1.0)
	other.frame = Vector3(0, 0, rooms[pos[o].x].size)
	_chain.push_back(o)
	var did := _enter(o, e, trip.rect, other)
	_chain.resize(_chain.size() - 1)
	if did != MOVED:
		return STUCK
	if trip.flip:
		flips ^= 1 << e
	_place(e, trip)
	_outcome.swallowed = true
	return MOVED


## Appendix rule: leaning on a wall from inside moves the box you are in.
func _shove(e: int, trip: _Trip) -> int:
	if not inner_push or trip.to.x != pos[e].x:
		return STUCK
	var b := _box_of[trip.to.x]
	if b < 0 or pos[b].x < 0 or _chain.has(b):
		return STUCK
	if _move_pinned(b, mirrored(trip.d) if is_flipped(b) else trip.d) == STUCK:
		return STUCK
	return SHOVED


## Appendix rule: with no room outside the doorway, the box backs off and leaves the
## mover in its cell.
func _extrude(e: int, trip: _Trip) -> int:
	var b := trip.outer
	if _chain.has(b):
		return STUCK
	var cell := pos[b]
	if _move_pinned(b, (trip.d + 2) % 4) != MOVED or pos.has(cell):
		return STUCK
	trip.to = cell
	_place(e, trip)
	_outcome.exited = true
	return MOVED


func _move_pinned(b: int, d: int) -> int:
	var was := _pinned
	_pinned = true
	var did := _move(b, d)
	_pinned = was
	return did


func _place(e: int, trip: _Trip) -> void:
	var travel := Travel.new()
	travel.box = e
	travel.from_rect = trip.rect
	travel.frame = trip.frame
	travel.changed_room = trip.changed
	travel.jumped = trip.jumped
	travel.turned = trip.flip
	travel.from_room = pos[e].x
	travel.into = trip.into
	pos[e] = trip.to
	if trip.flip and boxes[e].turns():
		flips ^= 1 << e
	_moved |= 1 << e
	_outcome.travels.push_back(travel)
	if not is_controlled(e):
		_outcome.pushed = true


## A rect from inside box b, rewritten in the cells of the room b is in.
func _outward(rect: Vector3, b: int, size: int) -> Vector3:
	var x := size - rect.x - rect.z if is_flipped(b) else rect.x
	return Vector3(pos[b].y + x / size, pos[b].z + rect.y / size, rect.z / size)


## Rewrite a rect in the cells of a box's inside, given where that box is.
func _inward(rect: Vector3, at: Vector3, size: int, flipped: bool) -> Vector3:
	var out := Vector3((rect.x - at.x) * size, (rect.y - at.y) * size, rect.z * size) / at.z
	if flipped:
		out.x = size - out.x - out.z
	return out


# ---- setup ----------------------------------------------------------------------

func add_room(room_name: String, size: int, is_hidden := false) -> int:
	var room := Room.new()
	room.name = room_name
	room.size = size
	room.area = Rect2i(0, 0, size, size)
	room.walls.resize(size * size)
	room.hidden = is_hidden
	rooms.push_back(room)
	_box_of.push_back(-1)
	return rooms.size() - 1


func add_box(kind: Kind, box_name: String, at: Vector3i, inner := -1, ref := -1) -> int:
	var box := Box.new()
	box.kind = kind
	box.name = box_name
	box.inner = inner
	box.ref = ref
	boxes.push_back(box)
	pos.push_back(at)
	return boxes.size() - 1


## Index the boxes, and prepare the paradox boxes a level does not place itself.
func finish_setup() -> void:
	var real_rooms := PackedInt32Array()
	var loops := false
	for i in boxes.size():
		var box := boxes[i]
		if box.kind == Kind.ROOM or box.kind == Kind.EPS:
			_box_of[box.inner] = i
			real_rooms.push_back(box.inner)
		if box.kind == Kind.INF:
			_inf_of[Vector2i(box.ref, box.degree)] = i
		if box.kind == Kind.EPS:
			_eps_of[Vector2i(box.ref, box.degree)] = i
		loops = loops or box.kind == Kind.TWIN
	for r in real_rooms:  # a room somewhere inside itself
		var at := r
		for i in rooms.size():
			at = pos[_box_of[at]].x if at >= 0 and _box_of[at] >= 0 else -1
			loops = loops or at == r
	for r in real_rooms:
		var degree := _first_missing(_inf_of, r)
		if degree <= DEGREES and boxes.size() < MAX_BOXES:
			var void_room := add_room("v", 7, true)
			_appear(_inf_of, add_box(Kind.INF, "v", NOWHERE, -1, r), degree, void_room)
		degree = _first_missing(_eps_of, r)
		if degree <= DEGREES and loops and boxes.size() < MAX_BOXES:
			var void_room := add_room("w", 7, true)
			var inside := add_room("e", 5, true)
			for i in 5:
				for j in 5:
					var edge := i == 0 or j == 0 or i == 4 or j == 4
					rooms[inside].walls[j * 5 + i] = 1 if edge and i != 2 and j != 2 else 0
			var b := add_box(Kind.EPS, "e", NOWHERE, inside, r)
			_box_of[inside] = b
			_appear(_eps_of, b, degree, void_room)
	_start = snapshot()


func _first_missing(known: Dictionary, r: int) -> int:
	var degree := 1
	while known.has(Vector2i(r, degree)):
		degree += 1
	return degree


func _appear(known: Dictionary, b: int, degree: int, void_room: int) -> void:
	boxes[b].degree = degree
	known[Vector2i(boxes[b].ref, degree)] = b
	_spawn[b] = Vector3i(void_room, 3, 3)


## Pick up a half-played level. Undo leads back to the start. Places held before
## version 0.4 list the boxes only, and before 0.15.1 nobody noted how many moves had been
## made. Those count as a whole solution, so they never pass for a short one.
func resume(held: Array[Vector3i], moves := 0) -> void:
	_skipped = maxi((moves if moves > 0 else solution.length()) - 1, 0)
	_history = [_start.duplicate()]
	_future.clear()
	var shot := held.duplicate()
	if shot.size() == pos.size():
		shot.push_back(_start.back())
	_restore(shot)


## Jump to a position and forget how it was reached. For searching.
func go_to(shot: Array[Vector3i]) -> void:
	_history.clear()
	_future.clear()
	_restore(shot)


## Every position before this one, oldest first.
func past() -> Array:
	return _history.duplicate()


## The moves since the last time it stood at the start, or "" when they are not all known.
func route() -> String:
	var places := past()
	places.push_back(snapshot())
	var from := places.rfind(_start)
	var out := ""
	var trial := twin()
	for i in range(maxi(from, 0) + 1, places.size()):
		var found := -1
		for d in 4:
			trial.go_to(places[i - 1])
			if found < 0 and trial.step(d) and trial.snapshot() == places[i]:
				found = d
		if from < 0 or found < 0:
			return ""
		out += DIR_NAMES[found]
	return out


## Another puzzle at the same position, to try moves on. The rooms are shared, since they never change.
func twin() -> Puzzle:
	var p := Puzzle.new()
	for field in ["id", "rooms", "boxes", "solution", "enter_first", "extrude", "inner_push", "_box_of", "_inf_of", "_eps_of", "_spawn", "_start"]:
		p.set(field, get(field))
	p.go_to(snapshot())
	return p


## Tells one layout from another, to see whether a kept place still belongs to it.
func stamp() -> int:
	return hash([rooms.map(func(r: Room) -> Array: return [r.size, range(r.size * r.size).map(func(i: int) -> bool: return r.is_wall(i % r.size, i / r.size))]), _start])


func can_resume(held: Array[Vector3i]) -> bool:
	return held.size() == pos.size() + 1 or held.size() == pos.size()
