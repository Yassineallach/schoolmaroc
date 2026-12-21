class_name Pane
## One puzzle: the outline of the window, its rules, its clues and its solution.
##
## Cells are numbered row by row, skipping holes. An edge joins two neighbouring
## cells: direction 0 is the right side of cell (x, y), direction 1 the bottom.
## A corner (x, y) is the top-left corner of cell (x, y).

const MAX_CELLS := 64
const MAX_SIDE := 10
const EDGE_CLUES: Array[String] = ["gemini", "delta", "ineq", "diff"]
const CELL_CLUES: Array[String] = ["area", "poly", "palisade", "symbol"]

var id := ""
var title := ""
var island := 0
var hidden := false
var rows: PackedStringArray
var rules: Array = []
var clues: Array = []
var solution: PackedStringArray

var width := 0
var height := 0
var cells: Array[Vector2i] = []
var index := {}  # Vector2i -> cell number
var edges: Array[Vector2i] = []  # the two cell numbers
var edge_pos: Array[Vector3i] = []  # x, y, direction
var edge_index := {}  # Vector3i -> edge number
var cell_edges: Array = []  # per cell: edge number to the right, down, left, up, or -1
var locked := {}  # edge number -> true where a clue sits on the lead
var cell_clue := {}  # cell number -> clue
var edge_clue := {}  # edge number -> clue
var corner_clue := {}  # Vector2i -> clue


static func from_dict(d: Dictionary) -> Pane:
	var p := Pane.new()
	p.id = str(d.get("id", ""))
	p.title = str(d.get("title", ""))
	p.island = int(d.get("island", 0))
	p.hidden = bool(d.get("hidden", false))
	p.rows = PackedStringArray(d.get("rows", []))
	p.rules = d.get("rules", [])
	p.clues = d.get("clues", [])
	p.solution = PackedStringArray(d.get("solution", []))
	p.rebuild()
	return p


func to_dict() -> Dictionary:
	return {"id": id, "title": title, "rows": Array(rows), "rules": rules, "clues": clues,
			"solution": Array(solution)}


func rebuild() -> void:
	height = rows.size()
	width = rows[0].length() if height > 0 else 0
	cells.clear()
	index.clear()
	edges.clear()
	edge_pos.clear()
	edge_index.clear()
	cell_edges.clear()
	locked.clear()
	cell_clue.clear()
	edge_clue.clear()
	corner_clue.clear()
	for y in height:
		for x in width:
			if rows[y][x] != "#":
				index[Vector2i(x, y)] = cells.size()
				cells.append(Vector2i(x, y))
	for i in cells.size():
		cell_edges.append([-1, -1, -1, -1])
	for i in cells.size():
		for d in 2:
			var j: int = index.get(cells[i] + (Vector2i.RIGHT if d == 0 else Vector2i.DOWN), -1)
			if j >= 0:
				var e := edges.size()
				edges.append(Vector2i(i, j))
				edge_pos.append(Vector3i(cells[i].x, cells[i].y, d))
				edge_index[edge_pos[e]] = e
				cell_edges[i][d] = e
				cell_edges[j][d + 2] = e
	for c in clues:
		var at := Vector2i(int(c.x), int(c.y))
		if c.t == "watch":
			corner_clue[at] = c
		elif EDGE_CLUES.has(c.t):
			var e: int = edge_index.get(Vector3i(at.x, at.y, int(c.d)), -1)
			if e >= 0:
				edge_clue[e] = c
				locked[e] = true
		elif index.has(at):
			cell_clue[index[at]] = c


func rule(type: String) -> Dictionary:
	for r in rules:
		if r.t == type:
			return r
	return {}


## Rule and clue types in play, in the order the player should read them.
func active_types() -> Array[String]:
	var out: Array[String] = []
	for t in RuleBook.ORDER:
		if not rule(t).is_empty():
			out.append(t)
			continue
		for c in clues:
			if c.t == t:
				out.append(t)
				break
	return out


## The four cells around an inner corner, or an empty array beside a hole or the frame.
func corner_cells(at: Vector2i) -> Array[int]:
	var out: Array[int] = []
	for o in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
		if not index.has(at + o):
			return []
		out.append(index[at + o])
	return out


func solution_cuts() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(edges.size())
	if solution.size() != height:
		return out
	for e in edges.size():
		var a := cells[edges[e].x]
		var b := cells[edges[e].y]
		out[e] = int(solution[a.y][a.x] != solution[b.y][b.x])
	return out


## Region number of every cell for a set of cuts.
func regions(cuts: PackedByteArray) -> PackedInt32Array:
	var owner := PackedInt32Array()
	owner.resize(cells.size())
	owner.fill(-1)
	var next := 0
	for start in cells.size():
		if owner[start] >= 0:
			continue
		var stack: Array[int] = [start]
		owner[start] = next
		while not stack.is_empty():
			var i: int = stack.pop_back()
			for e: int in cell_edges[i]:
				if e < 0 or cuts[e]:
					continue
				var j := edges[e].y if edges[e].x == i else edges[e].x
				if owner[j] < 0:
					owner[j] = next
					stack.append(j)
		next += 1
	return owner


func is_connected_board() -> bool:
	var none := PackedByteArray()
	none.resize(edges.size())
	var owner := regions(none)
	return not cells.is_empty() and Array(owner).max() == 0


## Which sides of a cell carry lead: 0 none, 1 one, 2 a corner, 3 two opposite,
## 4 three, 5 all four. The frame and holes count as lead.
func palisade_at(cell: int, owner: PackedInt32Array) -> int:
	var sides := 0
	for d in 4:
		var e: int = cell_edges[cell][d]
		if e < 0 or owner[edges[e].x] != owner[edges[e].y]:
			sides |= 1 << d
	match sides:
		0:
			return 0
		1, 2, 4, 8:
			return 1
		5, 10:
			return 3
		15:
			return 5
	return 2 if [3, 6, 9, 12].has(sides) else 4


const _SHARE_PREFIX := "LEAD1."


func to_code() -> String:
	var d := to_dict()
	d.erase("id")
	var raw := JSON.stringify(d).to_utf8_buffer()
	return _SHARE_PREFIX + Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))


## Returns null when the text is not a valid pane. Codes come from other
## people, so every field is checked before the game uses it.
static func from_code(code: String) -> Pane:
	code = code.strip_edges()
	if not code.begins_with(_SHARE_PREFIX) or code.length() > 8000:
		return null
	var raw := Marshalls.base64_to_raw(code.substr(_SHARE_PREFIX.length()))
	if raw.is_empty():
		return null
	var text := raw.decompress_dynamic(65536, FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8()
	var json := JSON.new()
	if text == "" or json.parse(text) != OK:
		return null
	var clean := PaneCheck.clean(json.data)
	return null if clean.is_empty() else Pane.from_dict(clean)
