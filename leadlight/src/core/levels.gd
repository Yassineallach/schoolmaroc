extends Node
## Loads the shipped panes and answers questions about progress.

const ISLANDS := [
	{"name": "The Landing", "intro": "Size and rectangles"},
	{"name": "Rose Garden", "intro": "Symbols"},
	{"name": "Palisade Cliffs", "intro": "Outlines and shapes"},
	{"name": "Twin Spires", "intro": "Same and different"},
	{"name": "The Observatory", "intro": "Comparing pieces"},
	{"name": "Crown Cathedral", "intro": "Everything together"},
]
## Share of an island's visible panes that opens the next bridge.
const GATE := 0.7

var panes := {}  # id -> Pane
var by_island: Array = []  # per island: ids, hidden ones last


func _ready() -> void:
	for i in ISLANDS.size():
		by_island.append([] as Array[String])
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json"))
	for d: Dictionary in data:
		var pane := Pane.from_dict(d)
		pane.island = int(d.island) - 1
		var place := by_island[pane.island] as Array[String]
		pane.title = "Hidden pane" if pane.hidden else "Pane %d" % (place.size() + 1)
		panes[pane.id] = pane
		place.append(pane.id)


func visible_ids(island: int) -> Array[String]:
	return by_island[island].filter(func(id: String) -> bool: return not panes[id].hidden)


func hidden_ids(island: int) -> Array[String]:
	return by_island[island].filter(func(id: String) -> bool: return panes[id].hidden)


func solved_count(ids: Array[String]) -> int:
	return ids.filter(func(id: String) -> bool: return Save.is_solved(id)).size()


func gate_need(island: int) -> int:
	return ceili(visible_ids(island).size() * GATE)


func is_open(island: int) -> bool:
	return island == 0 or solved_count(visible_ids(island - 1)) >= gate_need(island - 1)


func open_count() -> int:
	var n := 1
	while n < ISLANDS.size() and is_open(n):
		n += 1
	return n


## State of an island's great window.
func window_state(island: int) -> String:
	var seen := visible_ids(island)
	var solved := solved_count(seen)
	if solved == seen.size():
		return "gold" if solved_count(hidden_ids(island)) == hidden_ids(island).size() else "silver"
	if solved >= gate_need(island):
		return "restored"
	return "unvisited" if solved == 0 else "in progress"


## The pane to try next: the first unsolved visible one on an open island.
func next_id() -> String:
	for i in open_count():
		for id in visible_ids(i):
			if not Save.is_solved(id):
				return id
	return ""


## The unsolved pane that follows this one on the same island.
func after(id: String) -> String:
	if not panes.has(id):
		return ""
	var ids := visible_ids(panes[id].island)
	var from := ids.find(id)
	for k in range(1, ids.size() + 1):
		var other := ids[(from + k) % ids.size()]
		if other != id and not Save.is_solved(other):
			return other
	return ""
