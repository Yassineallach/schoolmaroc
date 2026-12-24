class_name Moments
extends RefCounted
## Spots the surprising things a step can do, for the achievements. Kept apart from the
## rules, which do not need to know.

## `was` is the snapshot from before the step.
static func in_step(p: Puzzle, outcome: Puzzle.Outcome, was: Array[Vector3i]) -> PackedStringArray:
	var out := PackedStringArray()
	var had := [was.back().y, was.back().z]
	for travel in outcome.travels:
		var b := travel.box
		var from := was[b].x
		var to := p.pos[b].x
		var goes_in := to != from and p.box_of(to) >= 0 and was[p.box_of(to)].x == from
		if b in had:
			if goes_in:
				_note(out, "in")
			if travel.changed_room and to == from:
				_note(out, "itself")
			if (p.flips ^ was.back().x) >> b & 1:
				_note(out, "mirror")
			if p.boxes[b].kind == Puzzle.Kind.WALL:
				_note(out, "wall")
			if p.rooms[to].hidden and not p.rooms[from].hidden:
				_note(out, "void")
		elif goes_in and not outcome.swallowed:
			_note(out, "packed")
	for i in 2:
		if had[i] < 0:
			continue
		var room := was[had[i]].x
		var home := p.box_of(room)
		if home < 0 or p.pos[had[i]].x != room or was[home] == p.pos[home]:
			continue
		if was[home].x == room:
			_note(out, "moving")  # the box moved was the one they stand in
		elif had[1 - i] >= 0 and was[had[1 - i]].x == was[home].x:
			_note(out, "lift")  # someone outside pushed the box with a friend in it
	if outcome.swallowed:
		_note(out, "eat")
	if outcome.infinite_exit:
		_note(out, "endless_out")
	if outcome.infinite_enter:
		_note(out, "endless_in")
	if outcome.possessed:
		_note(out, "eyes")
	return out


static func _note(out: PackedStringArray, what: String) -> void:
	if not out.has(what):
		out.push_back(what)


## Whether a level can be solved without this ever happening. Used by the tests: solving
## a level that cannot is proof that it did.
static func avoidable(p: Puzzle, what: String, most := 4000) -> bool:
	var start := p.snapshot()
	var seen := {start: true}
	var todo: Array = [start]
	while not todo.is_empty():
		var at: Array[Vector3i] = todo.pop_back()
		for d in 4:
			p.go_to(at)
			var outcome := p.step(d)
			if outcome == null or in_step(p, outcome, at).has(what):
				continue
			if p.is_solved():
				return true
			var next := p.snapshot()
			if not seen.has(next):
				if seen.size() >= most:
					return true  # too many to be sure
				seen[next] = true
				todo.push_back(next)
	return false
