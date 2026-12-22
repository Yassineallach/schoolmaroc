class_name Catalog
extends RefCounted
## The worlds in play order, and which levels are open.

const WORLDS: Array[Dictionary] = [
	{"file": "01_push", "name": "Blocks", "color": "crate", "mood": "calm"},
	{"file": "02_enter", "name": "Toy box", "color": "A", "mood": "calm"},
	{"file": "03_carry", "name": "Unpacking", "color": "B", "mood": "calm"},
	{"file": "04_full", "name": "Full box", "color": "iron", "mood": "calm"},
	{"file": "05_itself", "name": "Nesting doll", "color": "C", "mood": "warm"},
	{"file": "06_eat", "name": "Hungry", "color": "green", "mood": "warm"},
	{"file": "07_endless_in", "name": "Bottomless", "color": "ash", "mood": "strange"},
	{"file": "08_endless_out", "name": "Night sky", "color": "night", "mood": "strange"},
	{"file": "09_next_door", "name": "Next door", "color": "D", "mood": "calm"},
	{"file": "10_mirror", "name": "Mirror", "color": "A", "mood": "strange"},
	{"file": "11_company", "name": "Company", "color": "player", "mood": "warm"},
	{"file": "12_eyes", "name": "Borrowed eyes", "color": "B", "mood": "warm"},
	{"file": "13_deep_sky", "name": "Deep sky", "color": "night", "mood": "strange"},
	{"file": "14_together", "name": "Playtime", "color": "crate", "mood": "warm"},
	{"file": "15_house_rules", "name": "House rules", "color": "C", "mood": "calm"},
	{"file": "16_appendix", "name": "Odds and ends", "color": "wood", "mood": "strange"},
]
## Main levels open past the last solved one, so one hard puzzle never stops play.
const LOOKAHEAD := 2
## Shown beside the board, because these levels bend a rule learned earlier.
const HOUSE_RULES := {
	"enterfirst": "House rule: going in comes before pushing",
	"extrude": "House rule: step out against a wall and the box moves back",
	"innerpush": "House rule: push a wall from inside to move the box",
}

static var _levels: Array = []


static func levels(world: int) -> Array:
	if _levels.is_empty():
		for w in WORLDS:
			_levels.push_back(LevelFile.load_all("res://levels/%s.txt" % w.file))
	return _levels[world]


static func color(world: int) -> Color:
	match WORLDS[world].color:
		"crate": return Palette.CRATE
		"iron": return Palette.IRON
		"green": return Palette.GREEN
		"night": return Palette.NIGHT
		"ash": return Palette.ASH
		"player": return Palette.PLAYER
		"wood": return Palette.WOOD
	return Palette.room(WORLDS[world].color)


## Side levels are extras: nothing waits for them. Each file lists them last.
static func is_side(world: int, index: int) -> bool:
	return levels(world)[index].side


static func main_count(world: int) -> int:
	return levels(world).filter(func(level: Dictionary) -> bool: return not level.side).size()


static func solved_count(world: int, side: bool) -> int:
	return levels(world).filter(func(level: Dictionary) -> bool:
		return level.side == side and Progress.is_solved(level.id)).size()


static func is_complete(world: int) -> bool:
	return solved_count(world, false) + solved_count(world, true) == levels(world).size()


## A world opens once all but LOOKAHEAD - 1 main levels of the one before are solved.
## A world with solved levels stays open, so adding one before it locks nobody out.
static func is_world_open(world: int) -> bool:
	if world == 0 or Progress.open_all or solved_count(world, false) + solved_count(world, true) > 0:
		return true
	return is_world_open(world - 1) and solved_count(world - 1, false) >= main_count(world - 1) - LOOKAHEAD + 1


static func is_level_open(world: int, index: int) -> bool:
	if Progress.open_all or Progress.is_solved(levels(world)[index].id):
		return true
	if not is_world_open(world):
		return false
	var unsolved_before := 0
	for i in index:
		if not is_side(world, i) and not Progress.is_solved(levels(world)[i].id):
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
