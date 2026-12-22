class_name Puzzle
extends RefCounted
## The rules of Tuckbox, with no drawing and no input.
## tools/levelsmith/engine.hpp holds the same rules in C++ for the level search.
## tests/run_tests.gd replays random play through both and compares every state.

enum Kind { PLAYER, CRATE, GREEN, ROOM, TWIN, INF, EPS }

const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const DIR_NAMES := "urdl"
const NOWHERE := Vector3i(-1, 0, 0)
const MAX_BOXES := 18


class Room:
	var name: String
	var size: int
	var walls: PackedByteArray
	var hidden := false
	var goals: Array[Goal] = []

	func is_wall(x: int, y: int) -> bool:
		return walls[y * size + x] != 0


class Goal:
	var cell: Vector2i
	var type: String  # "@" player, "*" crate, "%" green, "A".."F" that box


class Box:
	var kind: Kind
	var name: String
	var inner := -1  # room you land in when entering
	var ref := -1  # room whose paradox this box resolves
	var heavy := false  # cannot be pushed while something is inside


## One box's journey during a move. from_rect is where the box started, written
## in the coordinates of the room it ended in: Vector3(x, y, size in cells).
class Travel:
	var box: int
	var from_rect: Vector3
	var frame: Vector3  # the old room's whole floor, in the new room's coordinates
	var changed_room := false
	var jumped := false  # went through a paradox, so there is no continuous zoom
	var eaten := false


## What one step did, for animation and sound.
class Outcome:
	var travels: Array[Travel] = []
	var pushed := false
	var entered := false
	var exited := false
	var ate := false
	var infinite_exit := false
	var infinite_enter := false


var id := ""
var rooms: Array[Room] = []
var boxes: Array[Box] = []
var pos: Array[Vector3i] = []  # per box: room, x, y
var solution := ""

var _box_of: PackedInt32Array
var _inf_of: PackedInt32Array
var _eps_of: PackedInt32Array
var _inf_spawn: Array[Vector3i] = []
var _eps_spawn: Array[Vector3i] = []
var _start: Array[Vector3i] = []
var _history: Array = []
var _future: Array = []
var _chain: PackedInt32Array
var _outcome: Outcome


func player_room() -> int:
	return pos[0].x


## The box that room r's exits lead out of, or -1.
func box_of(r: int) -> int:
	return _box_of[r]


func box_at(r: int, x: int, y: int) -> int:
	return pos.find(Vector3i(r, x, y))


func matches(b: int, type: String) -> bool:
	var box := boxes[b]
	match type:
		"@": return box.kind == Kind.PLAYER
		"*": return box.kind == Kind.CRATE
		"%": return box.kind == Kind.GREEN
	return box.kind == Kind.ROOM and box.name == type


func is_covered(r: int, goal: Goal) -> bool:
	var b := box_at(r, goal.cell.x, goal.cell.y)
	return b >= 0 and matches(b, goal.type)


## True when box b has anything in it. The player does not count.
func is_full(b: int) -> bool:
	var inner := boxes[b].inner
	for i in range(1, pos.size()):
		if pos[i].x == inner:
			return true
	return false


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


func move_count() -> int:
	return _history.size()


func undo() -> bool:
	if _history.is_empty():
		return false
	_future.push_back(pos.duplicate())
	pos = _history.pop_back()
	return true


func redo() -> bool:
	if _future.is_empty():
		return false
	_history.push_back(pos.duplicate())
	pos = _future.pop_back()
	return true


## Restart counts as a move, so an accidental tap can be undone.
func restart() -> bool:
	if pos == _start:
		return false
	_history.push_back(pos.duplicate())
	_future.clear()
	pos = _start.duplicate()
	return true


## Try to move the player. Returns null when the move is blocked.
func step(d: int) -> Outcome:
	var before := pos.duplicate()
	_outcome = Outcome.new()
	_chain = PackedInt32Array()
	if not _move(0, d):
		return null
	_history.push_back(before)
	_future.clear()
	return _outcome


# ---- resolution ---------------------------------------------------------------
# Every lookup happens on the way down and every change on the way back up, so a
# push that fails deep in the chain leaves nothing to clean up.

class _Trip:
	var to: Vector3i
	var rect: Vector3
	var frame: Vector3
	var visited := PackedInt32Array()
	var paradox_used := false
	var changed := false
	var jumped := false


func _move(e: int, d: int) -> bool:
	if boxes[e].heavy and is_full(e):
		return false
	_chain.push_back(e)
	var trip := _Trip.new()
	trip.rect = Vector3(pos[e].y, pos[e].z, 1.0)
	trip.frame = Vector3(0, 0, rooms[pos[e].x].size)
	var ok := _leave(e, d, trip) and _into(e, d, false, trip)
	_chain.resize(_chain.size() - 1)
	return ok


## Work out which cell the step leads to, climbing out through as many boxes as needed.
func _leave(e: int, d: int, trip: _Trip) -> bool:
	var v := DIRS[d]
	var t := pos[e] + Vector3i(0, v.x, v.y)
	var climbed := PackedInt32Array()
	var looped := false
	while true:
		var size := rooms[t.x].size
		if t.y >= 0 and t.z >= 0 and t.y < size and t.z < size:
			trip.to = t
			if climbed.size() > 0 or looped:
				_outcome.exited = true
			return true
		var hit := climbed.find(t.x)
		var b := -1
		if hit >= 0:
			# Climbing out came back to where it started: the endless way out.
			if looped:
				return false
			looped = true
			for i in range(hit, climbed.size()):
				var known := _inf_of[climbed[i]]
				if known >= 0 and pos[known].x >= 0:
					b = known
					break
			if b < 0:
				b = _inf_of[t.x]
				if b < 0:
					return false
				pos[b] = _inf_spawn[t.x]
			climbed.clear()
			trip.jumped = true
			_outcome.infinite_exit = true
			trip.rect = Vector3(pos[b].y + 0.35, pos[b].z + 0.35, 0.3)
			trip.frame = Vector3(pos[b].y, pos[b].z, 1.0)
		else:
			climbed.push_back(t.x)
			b = _box_of[t.x]
			if b < 0 or pos[b].x < 0:
				return false
			trip.rect = _outward(trip.rect, b, size)
			trip.frame = _outward(trip.frame, b, size)
		trip.changed = true
		t = pos[b] + Vector3i(0, v.x, v.y)
	return false


func _into(e: int, d: int, entered: bool, trip: _Trip) -> bool:
	var t := trip.to
	if rooms[t.x].is_wall(t.y, t.z):
		return false
	var o := pos.find(t)
	if o < 0:
		_place(e, trip)
		return true
	if o == e:
		return false
	if o == _chain[0]:
		_place(e, trip)  # the first pusher is on its way out of this cell
		return true
	if _chain.has(o):
		return false

	if entered and _try_eat(e, o, trip):
		return true
	if _move(o, d):
		_place(e, trip)
		return true

	var inner := boxes[o].inner
	if inner < 0:
		return false
	var rect := _inward(trip.rect, o, inner)
	var frame := _inward(trip.frame, o, inner)
	var hit := trip.visited.find(inner)
	if hit >= 0:
		# The way in leads back to the same doorway: the endless way in.
		if trip.paradox_used:
			return false
		var b := -1
		for i in range(hit, trip.visited.size()):
			var known := _eps_of[trip.visited[i]]
			if known >= 0 and pos[known].x >= 0:
				b = known
				break
		if b < 0:
			b = _eps_of[inner]
			if b < 0:
				return false
			pos[b] = _eps_spawn[inner]
		inner = boxes[b].inner
		trip.paradox_used = true
		trip.jumped = true
		trip.visited.clear()
	trip.visited.push_back(inner)
	var size := rooms[inner].size
	var mid := size / 2
	var v := DIRS[d]
	var cell := Vector2i(mid, mid) - v * mid
	if trip.jumped:
		rect = Vector3(cell.x - v.x, cell.y - v.y, 1.0)
		frame = Vector3(-size, -size, size * 3.0)
	trip.rect = rect
	trip.frame = frame
	trip.changed = true
	trip.to = Vector3i(inner, cell.x, cell.y)
	var paradox := trip.paradox_used
	if not _into(e, d, true, trip):
		return false
	_outcome.entered = true
	_outcome.infinite_enter = _outcome.infinite_enter or paradox
	return true


## A box that lands on another box in a doorway removes it. Green beats every
## other colour whichever side it is on. Crates and the player never eat.
func _try_eat(e: int, o: int, trip: _Trip) -> bool:
	if _appetite(e) == 0 or o == 0 or boxes[o].kind in [Kind.INF, Kind.EPS]:
		return false
	if trip.visited.has(boxes[o].inner):
		return false
	var loser := e if _appetite(o) > _appetite(e) else o
	if _holds(loser, pos[0].x) or _holds(loser, trip.to.x):
		return false
	_place(e, trip)
	var gone := Travel.new()
	gone.box = loser
	gone.eaten = true
	gone.from_rect = Vector3(trip.to.y, trip.to.z, 1.0)
	_outcome.travels.push_back(gone)
	pos[loser] = NOWHERE
	_outcome.ate = true
	return true


func _appetite(b: int) -> int:
	match boxes[b].kind:
		Kind.GREEN: return 2
		Kind.ROOM, Kind.TWIN: return 1
	return 0


## True when room r is somewhere inside box b.
func _holds(b: int, r: int) -> bool:
	if boxes[b].kind != Kind.ROOM and boxes[b].kind != Kind.EPS:
		return false
	for i in rooms.size():
		if r < 0:
			return false
		var o := _box_of[r]
		if o < 0:
			return false
		if o == b:
			return true
		r = pos[o].x
	return false


func _place(e: int, trip: _Trip) -> void:
	var travel := Travel.new()
	travel.box = e
	travel.from_rect = trip.rect
	travel.frame = trip.frame
	travel.changed_room = trip.changed
	travel.jumped = trip.jumped
	pos[e] = trip.to
	_outcome.travels.push_back(travel)
	if e != 0:
		_outcome.pushed = true


func _outward(rect: Vector3, b: int, size: int) -> Vector3:
	return Vector3(pos[b].y + rect.x / size, pos[b].z + rect.y / size, rect.z / size)


func _inward(rect: Vector3, b: int, inner: int) -> Vector3:
	var size := rooms[inner].size
	return Vector3((rect.x - pos[b].y) * size, (rect.y - pos[b].z) * size, rect.z * size)


# ---- setup ----------------------------------------------------------------------

func add_room(room_name: String, size: int, is_hidden := false) -> int:
	var room := Room.new()
	room.name = room_name
	room.size = size
	room.walls.resize(size * size)
	room.hidden = is_hidden
	rooms.push_back(room)
	_box_of.push_back(-1)
	_inf_of.push_back(-1)
	_eps_of.push_back(-1)
	_inf_spawn.push_back(NOWHERE)
	_eps_spawn.push_back(NOWHERE)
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


## Index the boxes and prepare the paradox boxes a level does not place itself.
func finish_setup() -> void:
	var real_rooms := PackedInt32Array()
	var has_twin := false
	for i in boxes.size():
		var box := boxes[i]
		if box.kind == Kind.ROOM or box.kind == Kind.EPS:
			_box_of[box.inner] = i
		if box.kind == Kind.INF:
			_inf_of[box.ref] = i
		if box.kind == Kind.EPS:
			_eps_of[box.ref] = i
		if box.kind == Kind.ROOM:
			real_rooms.push_back(box.inner)
		has_twin = has_twin or box.kind == Kind.TWIN
	for r in real_rooms:
		if _inf_of[r] < 0 and boxes.size() < MAX_BOXES:
			var void_room := add_room("v", 7, true)
			_inf_of[r] = add_box(Kind.INF, "v", NOWHERE, r, r)
			_inf_spawn[r] = Vector3i(void_room, 3, 3)
		if _eps_of[r] < 0 and has_twin and boxes.size() < MAX_BOXES:
			var void_room := add_room("w", 7, true)
			var inside := add_room("e", 5, true)
			for i in 5:
				for j in 5:
					var edge := i == 0 or j == 0 or i == 4 or j == 4
					rooms[inside].walls[j * 5 + i] = 1 if edge and i != 2 and j != 2 else 0
			_eps_of[r] = add_box(Kind.EPS, "e", NOWHERE, inside, r)
			_box_of[inside] = _eps_of[r]
			_eps_spawn[r] = Vector3i(void_room, 3, 3)
	_start = pos.duplicate()


## Pick up a half-played level. Undo leads back to the start.
func resume(positions: Array[Vector3i]) -> void:
	_history = [_start.duplicate()]
	_future.clear()
	pos = positions.duplicate()
