extends Node
## Loads the shipped panes and answers questions about progress.

const ISLANDS := Isles.LIST
## Share of an island's visible panes that opens the next bridge.
const GATE := 0.7
const GATE_MOST := 12  # and never more than this many
## The effort (see tools/puzzlegen/walk.py) below which a pane is rated 1, 2, 3 and so on. The rest are 7.
const STEPS: Array[float] = [4.0, 8.0, 14.0, 22.0, 34.0, 50.0]
const TIERS: Array[String] = ["Clear", "Amber", "Ruby"]

var panes := {}  # id -> Pane, not ready to play until asked for with pane()
var by_island: Array = []  # per island: ids, hidden ones last
var _seen: Array = []  # per island: the ids in plain sight
var _secret: Array = []


func _ready() -> void:
	for i in ISLANDS.size():
		by_island.append([] as Array[String])
		_seen.append([] as Array[String])
		_secret.append([] as Array[String])
	for d: Dictionary in all_data():
		var p := Pane.from_dict(d, false)
		p.island = int(d.island) - 1
		p.difficulty = rate(float(d.score))
		var group := (_secret if p.hidden else _seen)[p.island] as Array[String]
		panes[p.id] = p
		group.append(p.id)
	for i in ISLANDS.size():
		by_island[i].append_array(_seen[i])
		by_island[i].append_array(_secret[i])
	name_panes()


## Done again when the language changes.
func name_panes() -> void:
	for i in ISLANDS.size():
		for k in _seen[i].size():
			panes[_seen[i][k]].title = Words.fill("Pane {n}", {"n": k + 1})
		for id: String in _secret[i]:
			panes[id].title = Words.of("Hidden pane")


static func island_name(i: int) -> String:
	return Words.of(ISLANDS[i].name)


## Its number on the island and what it shows, such as "Pane 4, Windmill".
func full_title(id: String) -> String:
	var p: Pane = panes[id]
	return "%s, %s" % [p.title, Words.of(p.nick)] if p.nick else p.title


## The first six islands share a file, every later one has its own.
static func all_data() -> Array:
	var out: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json"))
	for i in range(7, ISLANDS.size() + 1):
		var path := "res://data/isles/%d.json" % i
		if FileAccess.file_exists(path):
			out.append_array(JSON.parse_string(FileAccess.get_file_as_string(path)))
	return out


## A pane with its cells and lines worked out.
func pane(id: String) -> Pane:
	return (panes[id] as Pane).ready()


static func rate(score: float) -> int:
	return 1 + STEPS.filter(func(s: float) -> bool: return score >= s).size()


## 0 clear, 1 amber, 2 ruby.
static func tier(difficulty: int) -> int:
	return 0 if difficulty < 3 else (1 if difficulty < 6 else 2)


static func rating_text(difficulty: int) -> String:
	return "%s %d" % [Words.of(TIERS[tier(difficulty)]), difficulty]


## "restored", "started" or "open".
func pane_state(id: String) -> String:
	if Save.is_solved(id):
		return "restored"
	var b: Dictionary = Save.boards.get(id, {})
	var laid: bool = str(b.get("cuts", "")).count("1") > pane(id).locked.size()
	return "started" if laid or not b.get("brushed", []).is_empty() else "open"


func pane_text(id: String) -> String:
	return ", ".join([full_title(id), rating_text(panes[id].difficulty), Words.fill("number {number}", {"number": panes[id].number()}),
			Words.of({"restored": "restored", "started": "started", "open": "not started"}[pane_state(id)])])


func visible_ids(island: int) -> Array[String]:
	return _seen[island]


func hidden_ids(island: int) -> Array[String]:
	return _secret[island]


## "without" leaves out panes, to tell how things stood before them.
func solved_count(ids: Array[String], without: Array = []) -> int:
	return ids.filter(func(id: String) -> bool: return Save.is_solved(id) and not without.has(id)).size()


func gate_need(island: int) -> int:
	return mini(GATE_MOST, ceili(visible_ids(island).size() * GATE))


func is_open(island: int) -> bool:
	return island == 0 or solved_count(visible_ids(island - 1)) >= gate_need(island - 1)


func open_count() -> int:
	var n := 1
	while n < ISLANDS.size() and is_open(n):
		n += 1
	return n


## Restored panes and all panes on a run of islands, hidden ones included.
func tally(first := 0, last := -1) -> Vector2i:
	var out := Vector2i.ZERO
	for i in range(first, ISLANDS.size() if last < 0 else last):
		out += Vector2i(solved_count(by_island[i]), by_island[i].size())
	return out


## State of an island's great window.
func window_state(island: int, without: Array = []) -> String:
	var seen := visible_ids(island)
	var solved := solved_count(seen, without)
	if solved == seen.size():
		return "gold" if solved_count(hidden_ids(island), without) == hidden_ids(island).size() else "silver"
	if solved >= gate_need(island):
		return "restored"
	return "unvisited" if solved == 0 else "in progress"


## 0 until the window is restored, then 1, 2 for silver and 3 for gold.
func stage(island: int, without: Array = []) -> int:
	return maxi(0, ["restored", "silver", "gold"].find(window_state(island, without)) + 1)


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
