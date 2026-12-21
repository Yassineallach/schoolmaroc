class_name BoardState
## The player's work on a pane: leads, joined cells, colours and notes, with undo.
##
## A line between two cells is lead, joined, or undecided. Undecided counts as open glass.

const COLOURS := 8

var pane: Pane
var cuts: PackedByteArray
var colours: PackedInt32Array  # per cell, -1 for clear glass
var cell_notes: Dictionary = {}  # cell number -> stamp text
var joined: Dictionary = {}  # edge number -> true where the player says two cells belong together
var auto_colour := true

var _past: Array = []
var _future: Array = []
var _held: Dictionary = {}


func _init(p: Pane) -> void:
	pane = p
	cuts = _blank_cuts()
	colours.resize(pane.cells.size())
	colours.fill(-1)


func _blank_cuts() -> PackedByteArray:
	var c := PackedByteArray()
	c.resize(pane.edges.size())
	for e: int in pane.locked:
		c[e] = 1
	return c


func _snapshot() -> Dictionary:
	return {"cuts": cuts.duplicate(), "colours": colours.duplicate(),
			"cell_notes": cell_notes.duplicate(), "joined": joined.duplicate()}


func _restore(s: Dictionary) -> void:
	cuts = s.cuts.duplicate()
	colours = s.colours.duplicate()
	cell_notes = s.cell_notes.duplicate()
	joined = s.joined.duplicate()


## One finger stroke is one undo step: begin before it, commit after it.
func begin() -> void:
	_held = _snapshot()


func commit() -> bool:
	if _held.is_empty():
		return false
	var before := _held
	_held = {}
	if before.cuts != cuts:
		_recolour(before.cuts, before.colours)
	if before == _snapshot():
		return false
	_past.append(before)
	_future.clear()
	return true


func can_undo() -> bool:
	return not _past.is_empty()


func can_redo() -> bool:
	return not _future.is_empty()


func undo() -> void:
	if can_undo():
		_future.append(_snapshot())
		_restore(_past.pop_back())


func redo() -> void:
	if can_redo():
		_past.append(_snapshot())
		_restore(_future.pop_back())


func restart() -> void:
	begin()
	cuts = _blank_cuts()
	colours.fill(-1)
	cell_notes = {}
	joined = {}
	var before := _held
	_held = {}
	if before != _snapshot():
		_past.append(before)
		_future.clear()


## False when the lead is fixed by a clue.
func set_cut(e: int, on: bool) -> bool:
	if pane.locked.has(e):
		return false
	cuts[e] = int(on)
	if on:
		joined.erase(e)
	return true


## Marking a line as joined lifts any lead on it.
func set_joined(e: int, on: bool) -> bool:
	if pane.locked.has(e):
		return false
	if on:
		cuts[e] = 0
		joined[e] = true
	else:
		joined.erase(e)
	return true


func paint(cell: int, colour: int) -> void:
	var owner := pane.regions(cuts)
	for i in owner.size():
		if owner[i] == owner[cell]:
			colours[i] = colour


func neighbours_colours(owner: PackedInt32Array, region: int) -> Dictionary:
	var used := {}
	for e in pane.edges:
		if owner[e.x] == region and owner[e.y] != region:
			used[colours[e.y]] = true
		elif owner[e.y] == region and owner[e.x] != region:
			used[colours[e.x]] = true
	return used


func _free_colour(owner: PackedInt32Array, region: int) -> int:
	var near := neighbours_colours(owner, region)
	var tally := {}
	for c in colours:
		tally[c] = tally.get(c, 0) + 1
	var best := -1
	for c in COLOURS:
		if not near.has(c) and (best < 0 or tally.get(c, 0) < tally.get(best, 0)):
			best = c
	return maxi(best, 0)


## Keeps the glass sensible after the leads change. A joined piece takes the
## colour of its larger part. When a piece is split the larger part keeps its
## colour and, with auto colour on, the smaller part gets a fresh one.
func _recolour(old_cuts: PackedByteArray, old: PackedInt32Array) -> void:
	var was := pane.regions(old_cuts)
	var now := pane.regions(cuts)
	var count: int = Array(now).max() + 1
	var members: Array = []
	for r in count:
		members.append([] as Array[int])
	for i in now.size():
		members[now[i]].append(i)
	var largest := {}  # old region -> [size, new region]
	for r in count:
		var tally := {}
		for i: int in members[r]:
			tally[old[i]] = tally.get(old[i], 0) + 1
		var top := -1
		for c: int in tally:
			if c >= 0 and (top < 0 or tally[c] > tally[top]):
				top = c
		for i: int in members[r]:
			colours[i] = top
		var from := was[members[r][0]]
		if members[r].size() > largest.get(from, [0, 0])[0]:
			largest[from] = [members[r].size(), r]
	if not auto_colour:
		return
	for r in count:
		if largest[was[members[r][0]]][1] == r:
			continue
		var c := _free_colour(now, r)
		for i: int in members[r]:
			colours[i] = c


## Colours whatever is still clear once the pane is solved.
func fill_blanks() -> void:
	var owner := pane.regions(cuts)
	for i in owner.size():
		if colours[i] < 0:
			paint(i, _free_colour(owner, owner[i]))


func to_dict() -> Dictionary:
	var notes := {}
	for k in cell_notes:
		notes[str(k)] = cell_notes[k]
	return {"cuts": "".join(Array(cuts).map(func(c: int) -> String: return str(c))),
			"colours": Array(colours), "cell_notes": notes, "joined": joined.keys()}


## Ignores a saved board that does not fit the pane, for example after a level changed.
func load_dict(d: Dictionary) -> void:
	var text := str(d.get("cuts", ""))
	var saved: Array = d.get("colours", [])
	if text.length() != cuts.size() or saved.size() != colours.size():
		return
	for e in cuts.size():
		cuts[e] = int(text[e] == "1" or pane.locked.has(e))
	for i in colours.size():
		colours[i] = clampi(int(saved[i]), -1, COLOURS - 1)
	for k in d.get("cell_notes", {}):
		if int(k) >= 0 and int(k) < colours.size():
			cell_notes[int(k)] = str(d.cell_notes[k]).left(1)
	# Saves from 0.1 kept a cross on the line, which meant the same thing.
	for e in d.get("joined", d.get("edge_notes", [])):
		if int(e) >= 0 and int(e) < cuts.size() and cuts[int(e)] == 0:
			joined[int(e)] = true
