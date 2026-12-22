class_name Checker
## Tests a set of cuts against every rule of a pane.
##
## Returns a list of findings, one per broken rule instance:
## {rule, cells: [cell numbers], edges: [...], clue: cell number, corner: Vector2i, data, final}
##
## "final" means more lead cannot repair it. A finding without it only says that
## a piece is not finished: it can still be divided.

const SIDES: Array[String] = ["to its right", "below it", "to its left", "above it"]

var pane: Pane
var cuts: PackedByteArray
var found: Array[Dictionary] = []

var _owner: PackedInt32Array
var _pieces: Array = []
var _keys: Array[String] = []
var _settled: Array[bool] = []  # pieces that cannot be divided any more
var _core: PackedInt32Array  # groups of cells that are sure to stay together
var _core_size: PackedInt32Array
var _core_top: PackedInt32Array  # the largest group in each piece


static func problems(p: Pane, lead: PackedByteArray, joined := {}) -> Array[Dictionary]:
	var c := Checker.new()
	c.pane = p
	c.cuts = lead
	c._measure(joined)
	c._check_loose()
	c._check_rules()
	c._check_clues()
	c._check_pairs()
	c._check_signs()
	c._check_corners()
	return c.found


func _add(rule: String, cells: Array, final: bool, more := {}) -> void:
	var f := {"rule": rule, "cells": cells, "final": final}
	f.merge(more)
	found.append(f)


func _measure(joined: Dictionary) -> void:
	_owner = pane.regions(cuts)
	var apart := PackedByteArray()
	apart.resize(cuts.size())
	apart.fill(1)
	for e: int in joined:
		apart[e] = 0
	_core = pane.regions(apart)
	_core_size.resize(_core.size())
	_core_size.fill(0)
	for c in _core:
		_core_size[c] += 1
	for i in _owner.size():
		while _pieces.size() <= _owner[i]:
			_pieces.append([] as Array[int])
		_pieces[_owner[i]].append(i)
	var least := _least_size()
	_core_top.resize(_pieces.size())
	_core_top.fill(0)
	for n in _pieces.size():
		_keys.append(Shapes.key(_positions(_pieces[n])))
		for i: int in _pieces[n]:
			if _core_size[_core[i]] > _core_size[_core_top[n]] or i == _pieces[n][0]:
				_core_top[n] = _core[i]
		var size: int = _pieces[n].size()
		_settled.append(_core_size[_core_top[n]] == size or size < least * 2)
		if _settled[n]:
			var whole := _core[_pieces[n][0]]
			_core_size[whole] = size
			_core_top[n] = whole
			for i: int in _pieces[n]:
				_core[i] = whole


## No piece may be smaller than this, so anything under twice the size stays whole.
func _least_size() -> int:
	var least := maxi(int(pane.rule("precision").get("n", 1)), int(pane.rule("range").get("lo", 1)))
	least = maxi(least, int(pane.rule("minimum").get("n", 1)))
	if not pane.rule("rose").is_empty():
		least = maxi(least, _kinds().size())
	if not pane.rule("bank").is_empty():
		least = maxi(least, _size_span(_bank()).x)
	return least


func _positions(piece: Array[int]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in piece:
		out.append(pane.cells[i])
	return out


func _kinds() -> Dictionary:
	var out := {}
	for c in pane.clues:
		if c.t == "symbol":
			out[int(c.n)] = true
	return out


func _bank() -> Dictionary:
	var out := {}
	for s in pane.rule("bank").get("shapes", []):
		out[Shapes.key(Shapes.parse(s))] = true
	return out


static func _size_span(bank: Dictionary) -> Vector2i:
	var span := Vector2i(99, 0)
	for k: String in bank:
		span = Vector2i(mini(span.x, k.count("X")), maxi(span.y, k.count("X")))
	return span


func _check_loose() -> void:
	for e in cuts.size():
		var a := pane.edges[e].x
		var b := pane.edges[e].y
		if cuts[e] and _owner[a] == _owner[b]:
			_add("loose", [], _core[a] == _core[b], {"edges": [e]})


func _check_rules() -> void:
	var kinds := _kinds()
	for r: Dictionary in pane.rules:
		var bank := _bank() if r.t == "bank" else {}
		var span := _size_span(bank)
		for n in _pieces.size():
			var size: int = _pieces[n].size()
			var top := _core_size[_core_top[n]]
			var most := 999  # the largest size this rule allows
			var bad := false
			var never := _settled[n]
			var count := 0
			match r.t:
				"precision":
					bad = size != int(r.n)
					most = int(r.n)
					never = never or size < most
				"range":
					bad = size < int(r.lo) or size > int(r.hi)
					most = int(r.hi)
					never = never or size < int(r.lo)
				"minimum":
					bad = size < int(r.n)
					never = true
				"maximum":
					bad = size > int(r.n)
					most = int(r.n)
				"boxy":
					bad = _keys[n].contains(".")
					never = never or bad and _box_blocked(n)
				"nonboxy":
					bad = not _keys[n].contains(".")
					never = never or not _keys[n].contains("/") or not _keys[n].contains("XX")
				"bank":
					bad = not bank.has(_keys[n])
					most = span.y
					never = never or size < span.x
				"solitude":
					var held := _symbols(_pieces[n], true)
					count = held.all
					bad = count != 1
					never = never or count == 0 or held.crowded
				"rose":
					var held := _symbols(_pieces[n])
					bad = held.kinds.size() != kinds.size() or held.all != kinds.size()
					never = never or held.kinds.size() < kinds.size() or held.twice
			if bad:
				var data: Dictionary = r.duplicate()
				data["have"] = count if r.t == "solitude" else size
				var cells: Array[int] = _pieces[n]
				if top > most and not never:
					cells = _group(n, _core_top[n])
					data.have = top
				_add(r.t, cells, never or top > most, {"data": data})


## Cells of a piece that the player joined. When these alone break a rule, they are
## the mistake, not the undivided glass around them.
func _group(n: int, core: int) -> Array[int]:
	var out: Array[int] = []
	for i: int in _pieces[n]:
		if _core[i] == core:
			out.append(i)
	return out


## "crowded": joined cells already hold two symbols. "twice": two of one kind.
## With "every", numbers, marks and small shapes count as symbols too.
func _symbols(piece: Array[int], every := false) -> Dictionary:
	var out := {"all": 0, "kinds": {}, "crowded": false, "twice": false}
	var groups := {}
	for i in piece:
		var c: Dictionary = pane.cell_clue.get(i, {})
		if c.is_empty() or (c.t != "symbol" and not every):
			continue
		var kind := int(c.get("n", 0))
		out.all += 1
		out.kinds[kind] = true
		var group: Dictionary = groups.get_or_add(_core[i], {})
		out.crowded = out.crowded or not group.is_empty()
		out.twice = out.twice or group.has(kind)
		group[kind] = true
	return out


## True when joined cells need a rectangle that this piece no longer covers.
func _box_blocked(n: int) -> bool:
	var boxes := {}
	for i: int in _pieces[n]:
		var at := Rect2i(pane.cells[i], Vector2i.ONE)
		boxes[_core[i]] = boxes[_core[i]].merge(at) if boxes.has(_core[i]) else at
	for box: Rect2i in boxes.values():
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var i: int = pane.index.get(Vector2i(x, y), -1)
				if i < 0 or _owner[i] != n:
					return true
	return false


func _check_clues() -> void:
	var numbers := {}  # joined group -> area number
	for i: int in pane.cell_clue:
		var c: Dictionary = pane.cell_clue[i]
		var n := _owner[i]
		var piece: Array[int] = _pieces[n]
		var core := _core_size[_core[i]]
		match c.t:
			"area":
				var want := int(c.n)
				var clash: bool = numbers.get(_core[i], want) != want
				numbers[_core[i]] = want
				if want != piece.size():
					var never := _settled[n] or piece.size() < want or clash
					var cells := _group(n, _core[i]) if core > want and not never else piece
					_add("area", cells, never or core > want, {"clue": i, "data": {"have": cells.size(), "n": want}})
			"poly":
				var want := Shapes.parse(c.shape)
				if Shapes.key(want) != _keys[n]:
					_add("poly", piece, _settled[n] or piece.size() <= want.size() or core > want.size(), {"clue": i})
			"compass":
				_check_compass(i, c)
			"palisade":
				if pane.palisade_at(i, _owner) != int(c.n):
					_add("palisade", [i], not pane.palisade_possible(i, int(c.n), cuts, _core), {"clue": i})


func _check_compass(i: int, c: Dictionary) -> void:
	var piece: Array[int] = _pieces[_owner[i]]
	var most := Shapes.reach(_positions(piece), pane.cells[i])
	var held := _group(_owner[i], _core[i])
	var fewest := Shapes.reach(_positions(held), pane.cells[i])
	var worst := {}
	for d in 4:
		var want := int(c.reach[d])
		if want < 0 or most[d] == want:
			continue
		var short := _settled[_owner[i]] or most[d] < want
		var over := fewest[d] > want and not short
		if worst.is_empty() or ((short or over) and not worst.never):
			worst = {"never": short or over, "cells": held if over else piece,
					"data": {"have": fewest[d] if over else most[d], "n": want, "side": SIDES[d]}}
	if not worst.is_empty():
		_add("compass", worst.cells, worst.never, {"clue": i, "data": worst.data})


func _check_pairs() -> void:
	var count := _pieces.size()
	if not pane.rule("match").is_empty():
		var usual := 0  # the most common shape is the one the odd pieces are held against
		for n in count:
			if _keys.count(_keys[n]) > _keys.count(_keys[usual]):
				usual = n
		for n in count:
			if _keys[n] != _keys[usual]:
				_add("match", _pieces[usual] + _pieces[n], _settled[n] and _settled[usual])
	if not pane.rule("mismatch").is_empty():
		for a in count:
			for b in range(a + 1, count):
				if _keys[a] == _keys[b]:
					_add("mismatch", _pieces[a] + _pieces[b], _settled[a] and _settled[b])
	for rule: String in ["sizesep", "mingle"]:
		if pane.rule(rule).is_empty():
			continue
		var seen := {}
		for e in pane.edges:
			var a := mini(_owner[e.x], _owner[e.y])
			var b := maxi(_owner[e.x], _owner[e.y])
			var alike: bool = _keys[a] == _keys[b] if rule == "mingle" else _pieces[a].size() == _pieces[b].size()
			if a != b and alike and not seen.has(Vector2i(a, b)):
				seen[Vector2i(a, b)] = true
				_add(rule, _pieces[a] + _pieces[b], _settled[a] and _settled[b])


## The four signs that sit on fixed lead.
func _check_signs() -> void:
	for e: int in pane.edge_clue:
		var c: Dictionary = pane.edge_clue[e]
		var a := _owner[pane.edges[e].x]
		var b := _owner[pane.edges[e].y]
		var core_a := _core[pane.edges[e].x]
		var core_b := _core[pane.edges[e].y]
		var most_a: int = _pieces[a].size()
		var most_b: int = _pieces[b].size()
		var least_a := most_a if _settled[a] else _core_size[core_a]
		var least_b := most_b if _settled[b] else _core_size[core_b]
		var gap := most_a - most_b
		var both := _settled[a] and _settled[b]
		var bad := a == b
		var never := core_a == core_b or (a == b and _settled[a])
		match c.t:
			"gemini":
				bad = bad or _keys[a] != _keys[b]
				never = never or both or most_a < least_b or most_b < least_a
			"delta":
				bad = bad or _keys[a] == _keys[b]
				never = never or both
			"ineq":
				bad = bad or gap * int(c.n) <= 0
				never = never or (most_a <= least_b if int(c.n) > 0 else most_b <= least_a)
			"diff":
				bad = bad or absi(gap) != int(c.n)
				never = never or maxi(most_a - least_b, most_b - least_a) < int(c.n) \
						or maxi(least_a - most_b, least_b - most_a) > int(c.n)
		if bad:
			_add(c.t, _pieces[a] if a == b else _pieces[a] + _pieces[b], never,
					{"edges": [e], "data": {"have": absi(gap), "n": c.get("n", 0)}})


func _check_corners() -> void:
	for at: Vector2i in pane.corner_clue:
		var q := pane.corner_cells(at)
		var want := int(pane.corner_clue[at].n)
		var meeting := {}
		var groups := {}
		for i in q:
			meeting[_owner[i]] = true
			groups[_core[i]] = true
		if meeting.size() != want:
			_add("watch", q, want < meeting.size() or want > groups.size(),
					{"corner": at, "data": {"have": meeting.size(), "n": want}})
	var bricky := not pane.rule("bricky").is_empty()
	var loopy := not pane.rule("loopy").is_empty()
	if not bricky and not loopy:
		return
	for p in pane.corners:
		var lines: int = p.frame
		var open := false
		for e: int in p.edges:
			var ends := pane.edges[e]
			if _owner[ends.x] != _owner[ends.y]:
				lines += 1
			elif _core[ends.x] != _core[ends.y]:
				open = true
		if bricky and lines == 4:
			_add("bricky", p.cells, true, {"corner": p.at})
		if loopy and lines % 2 == 1:
			_add("loopy", p.cells, not open, {"corner": p.at})
