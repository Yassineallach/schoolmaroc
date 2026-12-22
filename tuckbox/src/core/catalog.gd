class_name Catalog
extends RefCounted
## The worlds in play order, and which levels are open.

const WORLDS: Array[Dictionary] = [
	{"file": "01_push", "name": "Push", "color": "crate", "mood": "calm"},
	{"file": "02_enter", "name": "Enter", "color": "A", "mood": "calm"},
	{"file": "03_carry", "name": "Carry out", "color": "B", "mood": "calm"},
	{"file": "04_itself", "name": "Itself", "color": "C", "mood": "warm"},
	{"file": "05_endless_in", "name": "Endless in", "color": "ash", "mood": "strange"},
	{"file": "06_endless_out", "name": "Endless out", "color": "night", "mood": "strange"},
	{"file": "07_eat", "name": "Eat", "color": "green", "mood": "warm"},
	{"file": "08_together", "name": "Together", "color": "player", "mood": "warm"},
	{"file": "09_appendix", "name": "Appendix", "color": "wood", "mood": "strange"},
]
## Levels open past the last solved one, so one hard puzzle never stops play.
const LOOKAHEAD := 2

static var _levels: Array = []


static func levels(world: int) -> Array:
	if _levels.is_empty():
		for w in WORLDS:
			_levels.push_back(LevelFile.load_all("res://levels/%s.txt" % w.file))
	return _levels[world]


static func color(world: int) -> Color:
	match WORLDS[world].color:
		"crate": return Palette.CRATE
		"green": return Palette.GREEN
		"night": return Palette.NIGHT
		"ash": return Palette.ASH
		"player": return Palette.PLAYER
		"wood": return Palette.WOOD
	return Palette.room(WORLDS[world].color)


static func solved_count(world: int) -> int:
	var n := 0
	for level in levels(world):
		if Progress.is_solved(level.id):
			n += 1
	return n


static func is_complete(world: int) -> bool:
	return solved_count(world) == levels(world).size()


## A world opens once all but LOOKAHEAD - 1 levels of the one before are solved.
static func is_world_open(world: int) -> bool:
	if world == 0 or Progress.open_all:
		return true
	return is_world_open(world - 1) and solved_count(world - 1) >= levels(world - 1).size() - LOOKAHEAD + 1


static func is_level_open(world: int, index: int) -> bool:
	if Progress.open_all:
		return true
	if not is_world_open(world):
		return false
	var unsolved_before := 0
	for i in index:
		if not Progress.is_solved(levels(world)[i].id):
			unsolved_before += 1
	return unsolved_before < LOOKAHEAD


## Where "continue" leads: the first open unsolved level, or (-1, -1) at the end.
static func next_unsolved() -> Vector2i:
	for w in WORLDS.size():
		if not is_world_open(w):
			break
		for i in levels(w).size():
			if not Progress.is_solved(levels(w)[i].id) and is_level_open(w, i):
				return Vector2i(w, i)
	return Vector2i(-1, -1)
