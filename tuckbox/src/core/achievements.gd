class_name Achievements
extends RefCounted
## What there is to achieve: surprises a step can hold (see Moments), and work done.
## `art` is drawn by Badge.

## `proof` lists levels nobody can solve without it happening (a test tries), so that saves
## from before there were achievements get what they are owed.
const FINDS: Array[Dictionary] = [
	{"id": "in", "name": "Room for one", "how": "Go inside a box", "world": "02_enter", "proof": ["enter-1"], "art": "o:1:1:8 f:3.5:3.6:3"},
	{"id": "packed", "name": "All packed", "how": "Push one box into another", "world": "02_enter", "proof": ["enter-6", "carry-10"], "art": "o:1:1:8 c:3.5:3.6:3"},
	{"id": "itself", "name": "Still inside", "how": "Leave a box and find yourself in the same one", "world": "05_itself", "proof": ["itself-1"], "art": "o:0.5:0.5:9 o:2:3.2:3.6 f:6:3.7:2.5"},
	{"id": "moving", "name": "Moving house", "how": "Push the box you are standing in", "world": "05_itself", "proof": ["itself-17", "swap-1"], "art": "l:0:3.3:1.6 l:0:5:1.6 l:0:6.7:1.6 o:2.4:1.2:7.4 f:4.6:3.7:2.8"},
	{"id": "eat", "name": "Second helping", "how": "Push an open box over something else", "world": "06_eat", "proof": ["swallow-1"], "art": "o:3.4:1:6.4 c:1.4:3:2.9"},
	{"id": "endless_in", "name": "All the way down", "how": "Go in where there is no bottom", "world": "11_endless_in", "proof": ["in-1"], "art": "n:0.5:0.5:9 o:1.7:1.7:6.6 n:2.9:2.9:4.2 o:3.8:3.8:2.4"},
	{"id": "endless_out", "name": "Out of everywhere", "how": "Step out of a loop that never ends", "world": "12_endless_out", "proof": ["out-1"], "art": "n:0.5:0.5:9 i:5:5:3.3"},
	{"id": "void", "name": "Off the edge", "how": "Fall out of the world", "world": "13_lost", "proof": ["lost-15", "lost-16"], "art": "n:0.5:0.5:9 o:1.6:1.6:2.4 f:4.8:4.8:3.2"},
	{"id": "mirror", "name": "The other left", "how": "Come out the wrong way round", "world": "17_mirror", "proof": ["mirror-1"], "art": "f:0.6:3.4:3.2 v:5:1:8 f:6.2:3.4:3.2"},
	{"id": "eyes", "name": "Someone else", "how": "Become another box", "world": "20_eyes", "proof": ["eyes-1"], "art": "e:1.5:1.6:7"},
	{"id": "wall", "name": "Built in", "how": "Take a step as a wall", "world": "21_walls", "proof": ["walls-1"], "art": "b:0.4:3.2:3.4 b:6.2:3.2:3.4 w:2.8:2.6:4.4"},
	{"id": "lift", "name": "Give a friend a lift", "how": "Push a box while the other you is inside", "world": "19_company", "proof": [], "art": "f:0.2:3.7:2.8 o:3.2:1.8:6.6 f:5.1:3.8:2.7"},
]
const DEEDS: Array[Dictionary] = [
	{"id": "solve_25", "name": "Unwrapped", "how": "Solve 25 puzzles", "art": "c:3.4:1.6:3.2 c:1.7:5:3.2 c:5.1:5:3.2"},
	{"id": "solve_100", "name": "Worn paint", "how": "Solve 100 puzzles", "art": "c:3.7:0.8:2.6 c:2.35:3.55:2.6 c:5.05:3.55:2.6 c:1:6.3:2.6 c:3.7:6.3:2.6 c:6.4:6.3:2.6"},
	{"id": "solve_200", "name": "Loved to bits", "how": "Solve 200 puzzles", "art": "c:3.95:0.6:2.1 c:2.85:2.8:2.1 c:5.05:2.8:2.1 c:1.75:5:2.1 c:3.95:5:2.1 c:6.15:5:2.1 c:0.65:7.2:2.1 c:2.85:7.2:2.1 c:5.05:7.2:2.1 c:7.25:7.2:2.1"},
	{"id": "extra", "name": "Off the path", "how": "Solve an extra puzzle", "art": "l:0.4:7.4:9.2 v:5:4:3.4 o:2.9:0.8:4.2"},
	{"id": "extra_50", "name": "The long way round", "how": "Solve 50 extra puzzles", "art": "l:0.4:5:9.2 v:2.2:3:4 v:7.8:3:4 o:0.7:0.5:3 o:6.3:0.5:3 o:0.7:6.5:3 o:6.3:6.5:3"},
	{"id": "tough", "name": "More than a mouthful", "how": "Solve a tough extra", "art": "l:0.4:8.2:9.2 o:2.2:3:5.6 c:3.7:0.3:2.6 f:3.7:4.5:2.6"},
	{"id": "world", "name": "Nothing left over", "how": "Solve every puzzle in one world", "art": "o:0.8:0.8:2.6 o:3.7:0.8:2.6 o:6.6:0.8:2.6 o:0.8:3.7:2.6 o:3.7:3.7:2.6 o:6.6:3.7:2.6 o:0.8:6.6:2.6 o:3.7:6.6:2.6 o:6.6:6.6:2.6"},
	{"id": "everywhere", "name": "Every toy on the shelf", "how": "Solve a puzzle in every world", "art": "l:0:7.8:10 o:0.4:4.6:2.7 c:3.7:4.7:2.6 f:6.9:4.7:2.6"},
	{"id": "spare", "name": "Not a step to spare", "how": "Solve a puzzle of 20 moves or more in as few as can be", "art": "f:0.6:6.2:3 l:3.9:7.7:4.1 v:7.9:4.4:3.6 g:6.2:0.8:3.4"},
	{"id": "rules", "name": "House guest", "how": "Solve a puzzle with each of the three house rules", "art": "r:5:0.6:8.6 b:2:4.4:5.2 f:3.5:6:2.6"},
	{"id": "nut", "name": "Nutcracker", "how": "Solve a puzzle on the path of Hard nuts", "art": "a:5:5.2:3.6"},
	{"id": "nuts", "name": "Only shells left", "how": "Solve the whole path of Hard nuts", "art": "a:5:2.9:2.3 a:2.6:7:2.3 a:7.4:7:2.3"},
	{"id": "ending", "name": "Out of the box", "how": "Walk out at the end of the path", "art": "o:0.4:0.6:8.8 o:1.4:4:4.2 f:6.4:6.4:3"},
	{"id": "maker", "name": "Toymaker", "how": "Make a puzzle and solve it", "art": "g:0.4:0.6:4.2 b:5.4:0.6:4.2 b:0.4:5.4:4.2 f:5.7:5.7:3.6"},
	{"id": "all", "name": "Everything in its box", "how": "Solve every puzzle there is", "art": "o:0.2:0.2:9.6 o:1.6:1.6:6.8 o:2.8:2.8:4.4 f:3.9:3.9:2.2"},
]
const LONG_ENOUGH := 20  # for a shortest solution to be worth a mention


static func total() -> int:
	return FINDS.size() + DEEDS.size()


static func earned_count() -> int:
	return (FINDS + DEEDS).filter(func(a: Dictionary) -> bool: return Progress.has_earned(a.id)).size()


static func by_id(id: String) -> Dictionary:
	for a in FINDS + DEEDS:
		if a.id == id:
			return a
	return {}


static func color(a: Dictionary) -> Color:
	if a.has("world"):
		for w in Catalog.WORLDS:
			if w.file == a.world:
				return Color(w.color)
	return Color(Palette.SCHEMES[DEEDS.find(a) % Palette.SCHEMES.size()][0])


static func where(a: Dictionary) -> String:
	for w in Catalog.WORLDS:
		if w.file == a.world:
			return w.name
	return ""


## After a step in a level.
static func stepped(p: Puzzle, outcome: Puzzle.Outcome, was: Array[Vector3i]) -> void:
	Progress.earn(Moments.in_step(p, outcome, was))


## After a level is solved, and once when the game starts.
static func review() -> void:
	for level: Dictionary in _solved():
		Progress.doubt(level.id, level.solution.length())
	var due := PackedStringArray()
	for a in FINDS:
		if a.proof.any(func(id: String) -> bool: return Progress.is_solved(id)):
			due.push_back(a.id)
	for a in DEEDS:
		var so_far := progress(a.id)
		if so_far.x >= so_far.y:
			due.push_back(a.id)
	Progress.earn(due)


## How much is done, and how much it takes. Levels that have left the game do not count.
static func progress(id: String) -> Vector2i:
	match id:
		"solve_25": return Vector2i(_solved().size(), 25)
		"solve_100": return Vector2i(_solved().size(), 100)
		"solve_200": return Vector2i(_solved().size(), 200)
		"extra": return Vector2i(_solved().filter(_is_extra).size(), 1)
		"extra_50": return Vector2i(_solved().filter(_is_extra).size(), 50)
		"tough": return Vector2i(_solved().filter(func(level: Dictionary) -> bool: return level.tough).size(), 1)
		"world": return Vector2i(_worlds().filter(Catalog.is_complete).size(), 1)
		"everywhere": return Vector2i(_worlds().filter(_begun).size(), Catalog.WORLDS.size())
		"spare": return Vector2i(_solved().filter(_is_shortest).size(), 1)
		"rules": return Vector2i(Catalog.HOUSE_RULES.keys().filter(_has_met).size(), Catalog.HOUSE_RULES.size())
		"nut": return Vector2i(Catalog.solved_count(_challenge(), false), 1)
		"nuts": return Vector2i(Catalog.solved_count(_challenge(), false), Catalog.main_count(_challenge()))
		"ending", "maker": return Vector2i(0, 1)  # earned on the spot
		"all": return Vector2i(_solved().size(), _worlds().reduce(func(n: int, w: int) -> int: return n + Catalog.levels(w).size(), 0))
	return Vector2i(0, 1)


static func _worlds() -> Array:
	return range(Catalog.WORLDS.size())


static func _challenge() -> int:
	return Catalog.WORLDS.find_custom(func(w: Dictionary) -> bool: return w.file == Catalog.CHALLENGE)


static func _solved() -> Array:
	var out := []
	for w: int in _worlds():
		out.append_array(Catalog.levels(w).filter(func(level: Dictionary) -> bool: return Progress.is_solved(level.id)))
	return out


static func _begun(w: int) -> bool:
	return Catalog.solved_count(w, false) + Catalog.solved_count(w, true) > 0


static func _is_extra(level: Dictionary) -> bool:
	return level.side


## Every stored solution is a shortest one. Hints play it, so they do not count.
static func _is_shortest(level: Dictionary) -> bool:
	return level.solution.length() >= LONG_ENOUGH and Progress.best(level.id) == level.solution.length() and not Progress.was_helped(level.id)


static func _has_met(rule: String) -> bool:
	return _solved().any(func(level: Dictionary) -> bool: return level.rules.has(rule))
