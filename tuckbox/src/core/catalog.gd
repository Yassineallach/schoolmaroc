class_name Catalog
extends RefCounted
## The worlds in play order, and which levels are open.

const WORLDS: Array[Dictionary] = [
	{"file": "01_push", "name": "Blocks", "color": "ee9144"},
	{"file": "02_enter", "name": "Toy box", "color": "428cdb"},
	{"file": "03_carry", "name": "Unpacking", "color": "8e71d6"},
	{"file": "04_trays", "name": "Trays", "color": "e6cf9a"},
	{"file": "05_itself", "name": "Nesting doll", "color": "28a6a0"},
	{"file": "06_eat", "name": "Hungry", "color": "b2d546"},
	{"file": "07_swap", "name": "Swap shop", "color": "c77dd1"},
	{"file": "08_doors", "name": "Side doors", "color": "4eb05e"},
	{"file": "09_twins", "name": "Twins", "color": "d8557f"},
	{"file": "10_round", "name": "Round trip", "color": "c9a83e"},
	{"file": "11_endless_in", "name": "Bottomless", "color": "a28da7"},
	{"file": "12_endless_out", "name": "Night sky", "color": "6f7fd8"},
	{"file": "13_lost", "name": "Lost and found", "color": "7f8c9c"},
	{"file": "14_next_door", "name": "Next door", "color": "e98095"},
	{"file": "15_open", "name": "Open plan", "color": "97cf8f"},
	{"file": "16_long", "name": "Long boxes", "color": "d9694c"},
	{"file": "17_mirror", "name": "Mirror", "color": "68bde4"},
	{"file": "18_small", "name": "Thimbles", "color": "ecaedb"},
	{"file": "19_company", "name": "Company", "color": "f5cd43"},
	{"file": "20_eyes", "name": "Borrowed eyes", "color": "b59ce3"},
	{"file": "21_walls", "name": "Stubborn walls", "color": "a4775c"},
	{"file": "22_deep_sky", "name": "Deep sky", "color": "5f8fbf"},
	{"file": "23_together", "name": "Playtime", "color": "f0ad7f"},
	{"file": "24_house_rules", "name": "House rules", "color": "73d4ac"},
	{"file": "25_nuts", "name": "Hard nuts", "color": "a65394"},
	{"file": "26_appendix", "name": "Odds and ends", "color": "c98a5a"},
	{"file": "27_gallery", "name": "Gallery", "color": "d3c4a8"},
]
const CHALLENGE := "25_nuts"  # the first world behind the ending
## Main levels open past the last solved one, so one hard puzzle never stops play.
const LOOKAHEAD := 2
## Main puzzles that took the place of another, and which.
const REPLACED := {"round-21": "round-7", "round-22": "round-8", "swap-17": "swap-7"}
## Shown beside the board, because these levels bend a rule learned earlier.
const HOUSE_RULES := {
	"enterfirst": "House rule: going in comes before pushing",
	"extrude": "House rule: step out against a wall and the box moves back",
	"innerpush": "House rule: push a wall from inside to move the box",
}

static var _levels: Array = []
static var _mains := {}  # world -> how many main levels, asked for many times a frame by the map
static var _schemes := {}  # level id -> number
static var _last := Vector2i(-1, -1)


## The world's own piece of music.
static func tune(world: int) -> String:
	return WORLDS[world].file.substr(3)


static func levels(world: int) -> Array:
	if _levels.is_empty():
		for w in WORLDS:
			_levels.push_back(LevelFile.load_all("res://levels/%s.txt" % w.file))
	return _levels[world]


static func color(world: int) -> Color:
	return Color(WORLDS[world].color)


## Which coat of paint a level wears. Neighbours never share one.
static func scheme_of(id: String) -> int:
	if _schemes.is_empty():
		for w in WORLDS.size():
			for i in levels(w).size():
				_schemes[levels(w)[i].id] = (w * 5 + i) % Palette.SCHEMES.size()
	return _schemes.get(id, id.hash() % Palette.SCHEMES.size())


## Side levels are extras: nothing waits for them. Each file lists them last.
static func is_side(world: int, index: int) -> bool:
	return levels(world)[index].side


## The harder half of a world's extras.
static func is_tough(world: int, index: int) -> bool:
	return levels(world)[index].tough


static func main_count(world: int) -> int:
	if not _mains.has(world):
		_mains[world] = levels(world).filter(func(level: Dictionary) -> bool: return not level.side).size()
	return _mains[world]


static func solved_count(world: int, side: bool) -> int:
	return levels(world).filter(func(level: Dictionary) -> bool:
		return level.side == side and Progress.is_solved(level.id)).size()


## How many worlds have all their main levels solved. None before the first world has.
static func finished_worlds() -> int:
	var count := 0
	for w in WORLDS.size():
		if solved_count(w, false) == main_count(w):
			count += 1
		elif w == 0:
			return 0
	return count


## Solved puzzles of all worlds together, and how many there are.
static func all_solved() -> Vector2i:
	var out := Vector2i.ZERO
	for w in WORLDS.size():
		out += Vector2i(solved_count(w, false) + solved_count(w, true), levels(w).size())
	return out


static func is_complete(world: int) -> bool:
	return solved_count(world, false) + solved_count(world, true) == levels(world).size()


## Solved, or the puzzle that used to be in its place was. That keeps open what had opened,
## but the new one is still there to be solved.
static func _is_passed(level: Dictionary) -> bool:
	return Progress.is_solved(level.id) or Progress.is_solved(REPLACED.get(level.id, ""))


## A world opens once two thirds of the main levels of the one before are solved.
## A world with solved levels stays open, so adding one before it locks nobody out.
## The final challenge and the worlds after it open together, with the ending.
static func is_world_open(world: int) -> bool:
	if world == 0 or Progress.open_all or levels(world).any(_is_passed):
		return true
	if world > last_lesson().x:
		return has_ended()
	var passed := levels(world - 1).filter(func(level: Dictionary) -> bool: return not level.side and _is_passed(level)).size()
	return is_world_open(world - 1) and passed * 3 >= main_count(world - 1) * 2


## The end of the main path: its last level, in the world before the final challenge.
static func last_lesson() -> Vector2i:
	if _last.x < 0:
		for w in WORLDS.size():
			if WORLDS[w].file == CHALLENGE:
				_last = Vector2i(w - 1, main_count(w - 1) - 1)
	return _last


static func has_ended() -> bool:
	return Progress.is_solved(levels(last_lesson().x)[last_lesson().y].id)


static func is_level_open(world: int, index: int) -> bool:
	if Progress.open_all or Progress.is_solved(levels(world)[index].id):
		return true
	if not is_world_open(world):
		return false
	if WORLDS[world].file == CHALLENGE and is_side(world, index):
		return true  # its extras are the shorter ones, for when the path is stuck
	var unsolved_before := 0
	for i in index:
		if not is_side(world, i) and not _is_passed(levels(world)[i]):
			unsolved_before += 1
	return unsolved_before < LOOKAHEAD


## Where "continue" leads: the first open unsolved level, the main path before any
## extras, or (-1, -1) at the end.
static func next_unsolved() -> Vector2i:
	for side in [false, true]:
		for w in WORLDS.size():
			for i in levels(w).size():
				if is_side(w, i) == side and not Progress.is_solved(levels(w)[i].id) and is_level_open(w, i):
					return Vector2i(w, i)
	return Vector2i(-1, -1)


## "3", or "extra 2" for side levels, which are numbered apart.
static func level_name(world: int, index: int) -> String:
	var main := main_count(world)
	return "extra %d" % (index - main + 1) if is_side(world, index) else str(index + 1)
