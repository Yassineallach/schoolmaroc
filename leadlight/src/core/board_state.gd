class_name BoardState
## The player's work on a pane: leads, painted pieces, colours and notes, with undo.
##
## A line between two cells is lead, joined, or undecided. Undecided counts as open glass.
## Cells painted in one stroke are joined and form a group. Where two groups touch, the
## brush lays lead between them.

const COLOURS := 8

var pane: Pane
var cuts: PackedByteArray
var colours: PackedInt32Array  # per cell, -1 for clear glass
var cell_notes: Dictionary = {}  # cell number -> stamp text
var joined: Dictionary = {}  # edge number -> true where the player says two cells belong together
var brushed: Dictionary = {}  # cell number -> true for cells the brush has painted
var auto: Dictionary = {}  # edge number -> true for lead the brush laid between two groups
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
			"cell_notes": cell_notes.duplicate(), "joined": joined.duplicate(),
			"brushed": brushed.duplicate(), "auto": auto.duplicate()}


func _restore(s: Dictionary) -> void:
	cuts = s.cuts.duplicate()
	colours = s.colours.duplicate()
	cell_notes = s.cell_notes.duplicate()
	joined = s.joined.duplicate()
	brushed = s.brushed.duplicate()
	auto = s.auto.duplicate()


## One finger stroke is one undo step: begin before it, commit after it.
func begin() -> void:
	_held = _snapshot()


func commit() -> bool:
	if _held.is_empty():
		return false
	var before := _held
	_held = {}
	if before.cuts != cuts:
		_recolour(before)
	if before == _snapshot():
		return false
	_past.append(before)
	_future.clear()
	return true


## Puts the board back as it was at begin().
func cancel() -> void:
	if not _held.is_empty():
		_restore(_held)
		_held = {}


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
	brushed = {}
	auto = {}
	var before := _held
	_held = {}
	if before != _snapshot():
		_past.append(before)
		_future.clear()


## False when the lead is fixed by a clue. Lifting lead between two painted cells makes
## their groups one, because no lead between neighbours means one piece.
func set_cut(e: int, on: bool) -> bool:
	if pane.locked.has(e):
		return false
	cuts[e] = int(on)
	auto.erase(e)
	if on:
		joined.erase(e)
	elif brushed.has(pane.edges[e].x) and brushed.has(pane.edges[e].y):
		_merge(pane.edges[e].x, pane.edges[e].y)
	return true


## Group number of every cell: cells linked by joined lines share one.
func groups(lines := joined) -> PackedInt32Array:
	var apart := PackedByteArray()
	apart.resize(cuts.size())
	apart.fill(1)
	for e: int in lines:
		apart[e] = 0
	return pane.regions(apart)


func group_size(cell: int) -> int:
	var g := groups()
	return g.count(g[cell])


## Paints one cell. A cell that is painted already hands the new colour to its whole
## group. Colour -1 picks a fresh one, or keeps the group's own.
func paint(cell: int, colour: int) -> void:
	if not brushed.has(cell):
		brushed[cell] = true
		colours[cell] = colour if colour >= 0 else _fresh([cell])
		_settle(cell)
	elif colour >= 0:
		var g := groups()
		for i in g.size():
			if g[i] == g[cell]:
				colours[i] = colour


## Takes the cell "to" into the group of its neighbour "from", out of any other group.
## False when a clue holds lead between them.
func extend(from: int, to: int) -> bool:
	var e := edge_between(from, to)
	if e < 0 or pane.locked.has(e):
		return false
	if not brushed.has(from):
		paint(from, -1)
	var g := groups()
	if g[from] != g[to]:
		_loosen(to)
		brushed[to] = true
		colours[to] = colours[from]
	for near: int in pane.cell_edges[to]:
		if near >= 0 and not pane.locked.has(near) and (near == e or g[_other(near, to)] == g[from]):
			_link(near)
	_settle(to)
	return true


## Clears a cell's paint and its ties. Lead laid by hand stays.
func wipe(cell: int) -> void:
	_loosen(cell)
	brushed.erase(cell)
	colours[cell] = -1
	_settle(-1)


## Paints everything the lead encloses around a cell as one group.
func fill(cell: int, colour: int) -> void:
	var owner := pane.regions(cuts)
	if colour < 0:
		colour = _main_colour(owner, owner[cell])
	if colour < 0:
		colour = _free_colour(owner, owner[cell])
	for i in owner.size():
		if owner[i] == owner[cell]:
			brushed[i] = true
			colours[i] = colour
	for e in cuts.size():
		if owner[pane.edges[e].x] == owner[cell] and owner[pane.edges[e].y] == owner[cell] and not pane.locked.has(e):
			_link(e)
	_settle(cell)


## Gives a group another colour when it has grown until it touches its own colour.
func part_colours(cell: int) -> void:
	var g := groups()
	if neighbours_colours(g, g[cell]).has(colours[cell]):
		var members: Array[int] = []
		for i in g.size():
			if g[i] == g[cell]:
				members.append(i)
		var c := _fresh(members)
		for i in members:
			colours[i] = c


func edge_between(a: int, b: int) -> int:
	for e: int in pane.cell_edges[a]:
		if e >= 0 and _other(e, a) == b:
			return e
	return -1


func _other(e: int, cell: int) -> int:
	return pane.edges[e].y if pane.edges[e].x == cell else pane.edges[e].x


func _link(e: int) -> void:
	cuts[e] = 0
	auto.erase(e)
	joined[e] = true


func _loosen(cell: int) -> void:
	for e: int in pane.cell_edges[cell]:
		joined.erase(e)


func _merge(a: int, b: int) -> void:
	var g := groups()
	var from := g[b] if g.count(g[a]) >= g.count(g[b]) else g[a]
	var hue := colours[a] if from == g[b] else colours[b]
	for i in g.size():
		if g[i] == from:
			colours[i] = hue
	if g[a] == g[b]:
		_link(edge_between(a, b))
	else:
		for e in cuts.size():
			var pair := [g[pane.edges[e].x], g[pane.edges[e].y]]
			if pair.has(g[a]) and pair.has(g[b]) and not pane.locked.has(e):
				_link(e)
	_settle(a)


## Lifts lead that the brush laid and no longer needs, then lays it where the group of
## the given cell touches other groups.
func _settle(cell: int) -> void:
	var g := groups()
	for e: int in auto.keys():
		var p := pane.edges[e]
		if not brushed.has(p.x) or not brushed.has(p.y) or g[p.x] == g[p.y]:
			auto.erase(e)
			cuts[e] = 0
	if cell < 0:
		return
	for e in cuts.size():
		var p := pane.edges[e]
		if cuts[e] == 0 and brushed.has(p.x) and brushed.has(p.y) and g[p.x] != g[p.y] and g[cell] in [g[p.x], g[p.y]]:
			auto[e] = true
			cuts[e] = 1


func neighbours_colours(owner: PackedInt32Array, region: int) -> Dictionary:
	var used := {}
	for e in pane.edges:
		if owner[e.x] == region and owner[e.y] != region:
			used[colours[e.y]] = true
		elif owner[e.y] == region and owner[e.x] != region:
			used[colours[e.x]] = true
	return used


## The least used colour that no neighbour has.
func _free_colour(owner: PackedInt32Array, region: int) -> int:
	var near := neighbours_colours(owner, region)
	var best := -1
	for c in COLOURS:
		if not near.has(c) and (best < 0 or colours.count(c) < colours.count(best)):
			best = c
	return maxi(best, 0)


func _fresh(members: Array[int]) -> int:
	var owner := PackedInt32Array()
	owner.resize(colours.size())
	for i in members:
		owner[i] = 1
	return _free_colour(owner, 1)


## The most common colour in a region, or -1 when it is all clear.
func _main_colour(owner: PackedInt32Array, region: int) -> int:
	var tally := {}
	for i in owner.size():
		if owner[i] == region and colours[i] >= 0:
			tally[colours[i]] = tally.get(colours[i], 0) + 1
	var top := -1
	for c: int in tally:
		if top < 0 or tally[c] > tally[top]:
			top = c
	return top


## Keeps the glass sensible after the leads change. Unpainted cells that rejoin a larger
## region look like it again. With auto colour on, the smaller part of a split gets one
## colour: that of the only group in it, or a fresh one.
func _recolour(before: Dictionary) -> void:
	var was := pane.regions(before.cuts)
	var now := pane.regions(cuts)
	if auto_colour:
		_part_halves(groups(before.joined))
	var members: Array = []
	for i in now.size():
		while members.size() <= now[i]:
			members.append([] as Array[int])
		members[now[i]].append(i)
	var host: Array[int] = []  # per region: the old region most of it comes from
	var largest := {}  # old region -> its largest remaining part
	for r in members.size():
		var tally := {}
		for i: int in members[r]:
			tally[was[i]] = tally.get(was[i], 0) + 1
		var from: int = was[members[r][0]]
		for w: int in tally:
			if tally[w] > tally[from]:
				from = w
		host.append(from)
		if not largest.has(from) or members[r].size() > members[largest[from]].size():
			largest[from] = r
		if tally.size() > 1:
			_blend(members[r], was, from)
	if not auto_colour:
		return
	for r in members.size():
		if largest[host[r]] == r:
			continue
		var hues := {}
		for i: int in members[r]:
			if brushed.has(i):
				hues[colours[i]] = true
		if hues.size() > 1:
			continue
		var c: int = hues.keys()[0] if hues.size() == 1 else -1
		if c < 0:
			c = _free_colour(now, r)
		for i: int in members[r]:
			colours[i] = c


## When a group was cut in two, the larger part keeps the colour.
func _part_halves(old: PackedInt32Array) -> void:
	var g := groups()
	var keeper := {}  # old group -> its largest remaining part
	for i in g.size():
		if brushed.has(i) and (not keeper.has(old[i]) or g.count(g[i]) > g.count(keeper[old[i]])):
			keeper[old[i]] = g[i]
	var done := {}
	for i in g.size():
		if not brushed.has(i) or keeper[old[i]] == g[i] or done.has(g[i]):
			continue
		done[g[i]] = true
		# A part that changed hands already has its new owner's colour.
		if range(g.size()).any(func(j: int) -> bool: return g[j] == g[i] and keeper[old[j]] == g[i]):
			continue
		var c := _free_colour(g, g[i])
		for j in g.size():
			if g[j] == g[i]:
				colours[j] = c


func _blend(cells: Array[int], was: PackedInt32Array, from: int) -> void:
	var tally := {}
	for i in cells:
		if was[i] == from and not brushed.has(i):
			tally[colours[i]] = tally.get(colours[i], 0) + 1
	if tally.is_empty():
		return
	var top: int = tally.keys()[0]
	for c: int in tally:
		if tally[c] > tally[top]:
			top = c
	for i in cells:
		if was[i] != from and not brushed.has(i):
			colours[i] = top


## Gives every piece one colour once the pane is solved. A piece that already has one keeps it.
func fill_blanks() -> void:
	var owner := pane.regions(cuts)
	var mixed: Array[int] = []
	for i in owner.size():
		if colours[i] != colours[owner.find(owner[i])] and not mixed.has(owner[i]):
			mixed.append(owner[i])
	for r in Array(owner).max() + 1:
		var c := _main_colour(owner, r)
		if c < 0 or (mixed.has(r) and neighbours_colours(owner, r).has(c)):
			c = _free_colour(owner, r)
		for i in owner.size():
			if owner[i] == r:
				colours[i] = c


## The earliest step whose work is still on the board and disagrees with the answer, given
## as a piece number per cell. Returns {step, edges, joined}, or nothing when all is right.
## Step 0 is the board as it was opened.
func first_wrong(answer: PackedInt32Array) -> Dictionary:
	var out := {}
	for e in cuts.size():
		var same := answer[pane.edges[e].x] == answer[pane.edges[e].y]
		var tie := joined.has(e) and not same
		if not tie and not (cuts[e] and same and not pane.locked.has(e)):
			continue
		var step := _past.size()
		while step > 0 and (_past[step - 1].joined.has(e) if tie else _past[step - 1].cuts[e] == 1):
			step -= 1
		if out.is_empty() or step < out.step:
			out = {"step": step, "edges": [], "joined": tie}
		if step == out.step and tie == out.joined:
			out.edges.append(e)
	return out


## Undoes a step and everything after it.
func go_back(step: int) -> void:
	while step > 0 and _past.size() >= step:
		undo()


## How many pieces of the answer the lead does not cut out exactly yet.
func missing(answer: PackedInt32Array, lead := cuts) -> int:
	var open := {}
	for e in lead.size():
		var p := pane.edges[e]
		if (lead[e] == 1) == (answer[p.x] == answer[p.y]):
			open[answer[p.x]] = true
			open[answer[p.y]] = true
	return open.size()


## The piece of the answer to give away: one that is missing and leaves at least two others
## to find. The one that settles the least comes first. -1 when there is none.
func spare_piece(answer: PackedInt32Array) -> int:
	var before := missing(answer)
	var best := -1
	var most := 1
	if before < 3:
		return best
	for r in Array(answer).max() + 1:
		var left := missing(answer, _cut_out(answer, r))
		if left < before and left > most:
			most = left
			best = r
	return best


func _cut_out(answer: PackedInt32Array, piece: int) -> PackedByteArray:
	var lead := cuts.duplicate()
	for e in lead.size():
		var p := pane.edges[e]
		if answer[p.x] == piece or answer[p.y] == piece:
			lead[e] = int(answer[p.x] != answer[p.y])
	return lead


## Sets one piece of the answer as a single step that can be undone.
func place_piece(answer: PackedInt32Array, piece: int) -> void:
	begin()
	var members: Array[int] = []
	for i in answer.size():
		if answer[i] == piece:
			members.append(i)
	for i in members:
		_loosen(i)
		brushed[i] = true
	cuts = _cut_out(answer, piece)
	for i in members:
		for e: int in pane.cell_edges[i]:
			if e >= 0:
				auto.erase(e)
				if cuts[e] == 0:
					joined[e] = true
	var colour := _fresh(members)
	for i in members:
		colours[i] = colour
	commit()


func to_dict() -> Dictionary:
	var notes := {}
	for k in cell_notes:
		notes[str(k)] = cell_notes[k]
	return {"cuts": "".join(Array(cuts).map(func(c: int) -> String: return str(c))),
			"colours": Array(colours), "cell_notes": notes, "joined": joined.keys(),
			"brushed": brushed.keys(), "auto": auto.keys()}


## A restored pane needs only its colours, a letter for each cell. The leads are the answer.
func to_glass() -> Dictionary:
	return {"glass": "".join(Array(colours).map(func(c: int) -> String: return char(97 + c)))}


func _load_glass(text: String) -> void:
	if text.length() != colours.size() or pane.solution.size() != pane.height:
		return
	cuts = pane.solution_cuts()
	for i in colours.size():
		colours[i] = clampi(text.unicode_at(i) - 97, 0, COLOURS - 1)
		brushed[i] = true


## Ignores a saved board that does not fit the pane, for example after a level changed.
func load_dict(d: Dictionary) -> void:
	if d.get("glass") is String:
		_load_glass(d.glass)
		return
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
			brushed[pane.edges[int(e)].x] = true
			brushed[pane.edges[int(e)].y] = true
	for i in d.get("brushed", []):
		if int(i) >= 0 and int(i) < colours.size():
			brushed[int(i)] = true
	for i: int in brushed:
		if colours[i] < 0:
			var g := groups()
			var c := _free_colour(g, g[i])
			for j in g.size():
				if g[j] == g[i]:
					colours[j] = c
	for e in d.get("auto", []):
		if int(e) >= 0 and int(e) < cuts.size() and cuts[int(e)] and not pane.locked.has(int(e)):
			auto[int(e)] = true
