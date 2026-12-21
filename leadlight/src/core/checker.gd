class_name Checker
## Tests a set of cuts against every rule of a pane.
##
## Returns a list of problems, one per broken rule instance:
## {rule, cells: [cell numbers], edges: [...], corner: Vector2i or null, data}


static func problems(pane: Pane, cuts: PackedByteArray) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var owner := pane.regions(cuts)
	var pieces: Array = []
	for i in owner.size():
		while pieces.size() <= owner[i]:
			pieces.append([] as Array[int])
		pieces[owner[i]].append(i)
	var keys: Array[String] = []
	for p: Array[int] in pieces:
		keys.append(Shapes.key(_positions(pane, p)))

	for e in cuts.size():
		if cuts[e] and owner[pane.edges[e].x] == owner[pane.edges[e].y]:
			out.append({"rule": "loose", "cells": [], "edges": [e]})
	_check_pieces(pane, pieces, keys, out)
	_check_pairs(pane, owner, pieces, keys, out)
	_check_corners(pane, owner, out)
	return out


static func _positions(pane: Pane, piece: Array[int]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in piece:
		out.append(pane.cells[i])
	return out


static func _check_pieces(pane: Pane, pieces: Array, keys: Array[String], out: Array[Dictionary]) -> void:
	var kinds := {}
	for c in pane.clues:
		if c.t == "symbol":
			kinds[int(c.n)] = true
	var bank := {}
	for s in pane.rule("bank").get("shapes", []):
		bank[Shapes.key(Shapes.parse(s))] = true
	var pairs := {}
	if not pane.rule("mingle").is_empty():
		pairs = Shapes.joined_pairs(pane.rule("mingle").shapes)

	for n in pieces.size():
		var piece: Array[int] = pieces[n]
		var size := piece.size()
		var held := {}
		var symbols := 0
		for i in piece:
			var c: Dictionary = pane.cell_clue.get(i, {})
			if c.is_empty():
				continue
			match c.t:
				"symbol":
					symbols += 1
					held[int(c.n)] = held.get(int(c.n), 0) + 1
				"area":
					if int(c.n) != size:
						out.append({"rule": "area", "cells": piece, "data": {"have": size, "n": c.n}})
				"poly":
					if Shapes.key(Shapes.parse(c.shape)) != keys[n]:
						out.append({"rule": "poly", "cells": piece})
		for r in pane.rules:
			var bad := false
			match r.t:
				"precision":
					bad = size != int(r.n)
				"range":
					bad = size < int(r.lo) or size > int(r.hi)
				"boxy":
					bad = keys[n].contains(".")
				"bank":
					bad = not bank.has(keys[n])
				"mingle":
					bad = not pairs.has(keys[n])
				"solitude":
					bad = symbols > 1
				"rose":
					bad = held.size() != kinds.size() or symbols != kinds.size()
			if bad:
				var data: Dictionary = r.duplicate()
				data["have"] = size
				out.append({"rule": r.t, "cells": piece, "data": data})


static func _check_pairs(pane: Pane, owner: PackedInt32Array, pieces: Array, keys: Array[String],
		out: Array[Dictionary]) -> void:
	if not pane.rule("match").is_empty():
		var usual := 0  # the most common shape is the one the odd pieces are held against
		for n in pieces.size():
			if keys.count(keys[n]) > keys.count(keys[usual]):
				usual = n
		for n in pieces.size():
			if keys[n] != keys[usual]:
				out.append({"rule": "match", "cells": pieces[usual] + pieces[n]})
	if not pane.rule("mismatch").is_empty():
		for a in pieces.size():
			for b in range(a + 1, pieces.size()):
				if keys[a] == keys[b]:
					out.append({"rule": "mismatch", "cells": pieces[a] + pieces[b]})
	if not pane.rule("sizesep").is_empty():
		var seen := {}
		for e in pane.edges:
			var a := mini(owner[e.x], owner[e.y])
			var b := maxi(owner[e.x], owner[e.y])
			if a != b and pieces[a].size() == pieces[b].size() and not seen.has(Vector2i(a, b)):
				seen[Vector2i(a, b)] = true
				out.append({"rule": "sizesep", "cells": pieces[a] + pieces[b]})
	for e: int in pane.edge_clue:
		var c: Dictionary = pane.edge_clue[e]
		var a := owner[pane.edges[e].x]
		var b := owner[pane.edges[e].y]
		var gap: int = pieces[a].size() - pieces[b].size()
		var bad := a == b
		match c.t:
			"gemini":
				bad = bad or keys[a] != keys[b]
			"delta":
				bad = bad or keys[a] == keys[b]
			"ineq":
				bad = bad or gap * int(c.n) <= 0
			"diff":
				bad = bad or absi(gap) != int(c.n)
		if bad:
			out.append({"rule": c.t, "cells": pieces[a] if a == b else pieces[a] + pieces[b], "edges": [e],
					"data": {"have": absi(gap), "n": c.get("n", 0)}})


static func _check_corners(pane: Pane, owner: PackedInt32Array, out: Array[Dictionary]) -> void:
	for i: int in pane.cell_clue:
		var c: Dictionary = pane.cell_clue[i]
		if c.t == "palisade" and pane.palisade_at(i, owner) != int(c.n):
			out.append({"rule": "palisade", "cells": [i]})
	for at: Vector2i in pane.corner_clue:
		var meeting := {}
		for i in pane.corner_cells(at):
			meeting[owner[i]] = true
		if meeting.size() != int(pane.corner_clue[at].n):
			out.append({"rule": "watch", "cells": pane.corner_cells(at), "corner": at,
					"data": {"have": meeting.size(), "n": pane.corner_clue[at].n}})
	if pane.rule("bricky").is_empty():
		return
	for y in range(1, pane.height):
		for x in range(1, pane.width):
			var q := pane.corner_cells(Vector2i(x, y))
			if q.is_empty():
				continue
			var a := owner[q[0]]
			var b := owner[q[1]]
			var c := owner[q[2]]
			var d := owner[q[3]]
			if a != b and c != d and a != c and b != d:
				out.append({"rule": "bricky", "cells": q, "corner": Vector2i(x, y)})
