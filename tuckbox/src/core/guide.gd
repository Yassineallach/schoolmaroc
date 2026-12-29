class_name Guide
extends RefCounted
## Finds the way on from wherever the player has got to, for hints.
## The stored solution is a path through the puzzle. From a position on it the way is known.
## From any other the search looks for the nearest place on the path, or for the end. When
## there is none, it looks back through the moves made for the last place there was one.

const TIME := 3500  # milliseconds, for all of it
const MOST := 40000  # positions in one search

enum Found { WAY, DEAD_END, NOTHING }  # NOTHING: it ran out of time

var found := Found.NOTHING
var way := ""  # the moves on from here
var back := 0  # without a way on: how many moves to take back

var _puzzle: Puzzle
var _path := {}  # position -> how far along the solution it is
var _solution := ""
var _here: Array[Vector3i]
var _before: Array  # earlier positions, oldest first
var _ends := 0
var _unwanted := false
var _task := -1


## `level` as LevelFile reads it, and `p` as it is being played.
func _init(level: Dictionary, p: Puzzle) -> void:
	_puzzle = LevelFile.build(level)
	_solution = level.solution
	_here = p.snapshot()
	_before = p.past()


func start() -> void:
	_task = WorkerThreadPool.add_task(look)


func is_ready() -> bool:
	return _task < 0 or WorkerThreadPool.is_task_completed(_task)


## Call once when it is ready, or when the answer is no longer wanted.
func finish() -> void:
	if _task >= 0:
		_unwanted = true  # stop looking
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func look() -> void:
	_ends = Time.get_ticks_msec() + TIME
	for i in _solution.length() + 1:
		_path[_key(_puzzle.snapshot())] = i
		if i < _solution.length():
			_puzzle.step(Puzzle.DIR_NAMES.find(_solution[i]))
	var on := _way_from(_here)
	found = on[0]
	way = on[1]
	if found == Found.WAY:
		return
	# Once lost, a puzzle stays lost, so halving finds where it happened. Position 0 is the start.
	var good := 0
	var bad := _before.size()
	for i in range(bad - 1, 0, -1):
		if _path.has(_key(_before[i])):
			good = i
			break
	while bad - good > 1 and not _unwanted:
		var middle := (good + bad) >> 1
		if _way_from(_before[middle])[0] == Found.WAY:
			good = middle
		else:
			bad = middle
	back = _before.size() - good


## Whether there is a way on from a position, and what it is.
func _way_from(from: Array[Vector3i]) -> Array:
	var seen := {_key(from): true}
	var places: Array = [from]
	var came := PackedInt32Array([-1])  # from which place
	var by := PackedInt32Array([0])  # with which move
	var next := 0
	while next < places.size():
		var at: int = _path.get(_key(places[next]), -1)
		_puzzle.go_to(places[next])
		if at < 0 and _puzzle.is_solved():
			at = _solution.length()
		if at >= 0:
			var moves := ""
			var i := next
			while i > 0:
				moves = Puzzle.DIR_NAMES[by[i]] + moves
				i = came[i]
			return [Found.WAY, moves + _solution.substr(at)]
		if _unwanted or Time.get_ticks_msec() > _ends or places.size() > MOST:
			return [Found.NOTHING, ""]
		for d in 4:
			_puzzle.go_to(places[next])
			if _puzzle.step(d) == null:
				continue
			var shot := _puzzle.snapshot()
			var key := _key(shot)
			if not seen.has(key):
				seen[key] = true
				places.push_back(shot)
				came.push_back(next)
				by.push_back(d)
		next += 1
	return [Found.DEAD_END, ""]


## Two plain blocks are as good as each other, so it does not matter which is where.
func _key(shot: Array[Vector3i]) -> Array:
	var out := []
	var blocks := []
	for b in shot.size():
		if b < _puzzle.boxes.size() and _puzzle.boxes[b].kind == Puzzle.Kind.CRATE and not _puzzle.boxes[b].eyes:
			blocks.push_back(shot[b])
		else:
			out.push_back(shot[b])
	blocks.sort()
	out.append_array(blocks)
	return out


## The moves up to and with the next one that changes something, what that one does, to
## which box, and which way it goes. Leading up to it is only walking.
static func next_stretch(p: Puzzle, moves: String) -> Dictionary:
	var out := {"moves": moves, "what": "walk", "box": -1, "way": -1}
	if moves.is_empty():
		return out
	var trial := p.twin()
	for i in moves.length():
		var d := Puzzle.DIR_NAMES.find(moves[i])
		var me := trial.player()
		var was: Array[Vector3i] = trial.pos.duplicate()
		var turned := trial.is_flipped(me)
		var outcome := trial.step(d)
		if outcome == null:
			return out
		var what := ""
		var box := -1
		if outcome.possessed:
			what = "become"
			box = trial.player()
		elif outcome.swallowed:
			what = "swallow"
			box = _first_moved(trial, was, me)
		elif outcome.pushed:
			what = "push"
			box = _first_moved(trial, was, me)
		elif outcome.infinite_exit or outcome.exited:
			what = "leave"
			box = p.box_of(was[me].x)
		elif outcome.infinite_enter or outcome.entered:
			what = "enter"
			var step := Puzzle.DIRS[Puzzle.mirrored(d) if turned else d]
			box = was.find(was[me] + Vector3i(0, step.x, step.y))
			if box < 0:  # straight out of one box into the next
				box = trial.box_of(trial.pos[me].x)
		if what == "push" and box >= 0 and p.boxes[box].inner >= 0 and _is_in(trial, was, me, p.boxes[box].inner):
			what = "shift"
		if what != "":
			return {"moves": moves.left(i + 1), "what": what, "box": box, "way": d}
	return out


## Whether a box was somewhere inside a room.
static func _is_in(p: Puzzle, was: Array[Vector3i], b: int, r: int) -> bool:
	var at := was[b].x
	for i in p.rooms.size():
		if at == r:
			return true
		if at < 0 or p.box_of(at) < 0:
			return false
		at = was[p.box_of(at)].x
	return false


static func _first_moved(p: Puzzle, was: Array[Vector3i], me: int) -> int:
	for b in was.size():
		if b != me and was[b] != p.pos[b] and was[b].x >= 0 and not p.is_controlled(b):
			return b
	return -1


## What to say about it. Ways are as they look on the screen.
static func words(stretch: Dictionary) -> String:
	var side: String = ["up", "right", "down", "left"][stretch.way] if stretch.way >= 0 else ""
	match stretch.what:
		"push": return "Next, push the ringed box %s." % side if stretch.box >= 0 else "Next, push %s." % side
		"shift": return "Next, move %s, and the ringed box you are in moves too." % side
		"swallow": return "Next, push %s until one box goes over the other." % side
		"enter": return "Next, go into the ringed box, moving %s." % side
		"leave": return "Next, leave this room, moving %s." % side
		"become": return "Next, lean on the ringed box, moving %s." % side
	return "Now walk to the place with a face."
