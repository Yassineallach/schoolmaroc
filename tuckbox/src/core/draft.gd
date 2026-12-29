class_name Draft
extends RefCounted
## A puzzle being made. The editor changes this, and it is kept, tried out and passed on as
## level text (docs/LEVELS.md). Text from somebody else is checked line by line before
## anything is built from it.

const ROOMS := "OABCD"
const LARGEST := 11
const MOST_BOXES := 16  # the game adds a few of its own for endless loops
const LONGEST_TITLE := 28
const LONGEST_TEXT := 6000
const LONGEST_SOLUTION := 3000
const GLYPHS := "abcdfghjkmnqrstu"  # for the boxes that need a name of their own
const STAMP := "TB1."

class Thing:
	var kind := "block"  # player, block, stubborn, room, twin, endless
	var room := ""  # which room is inside it, or which one an endless box is for
	var at := Vector3i.ZERO  # number in ROOMS, x, y
	var eyes := false
	var flip := false
	var player := false  # a box the player starts out as
	var bottom := ""  # the room it catches those falling into, "" for none

	func copy() -> Thing:
		var out := Thing.new()
		for field in ["kind", "room", "at", "eyes", "flip", "player", "bottom"]:
			out.set(field, get(field))
		return out

var title := "My puzzle"
var sizes := {}  # room name -> cells across
var walls := {}  # Vector3i -> true
var goals := {}  # Vector3i -> "*" or "@"
var things: Array[Thing] = []
var rules: Array = []


static func fresh() -> Draft:
	var d := Draft.new()
	d.add_room("O", 7)
	d.put("player", Vector3i(0, 1, 3))
	d.put("block", Vector3i(0, 3, 3))
	d.goals[Vector3i(0, 5, 3)] = "*"
	return d


func copy() -> Draft:
	var d := Draft.new()
	d.title = title
	d.sizes = sizes.duplicate()
	d.walls = walls.duplicate()
	d.goals = goals.duplicate()
	d.rules = rules.duplicate()
	for thing in things:
		d.things.push_back(thing.copy())
	return d


# ---- changing it ----------------------------------------------------------------

## Walls all round, and for a room in a box one door.
func add_room(room: String, side: int) -> void:
	sizes[room] = side
	var r := ROOMS.find(room)
	for y in side:
		for x in side:
			if (x == 0 or y == 0 or x == side - 1 or y == side - 1) and not (room != "O" and y == side - 1 and x == side / 2):
				walls[Vector3i(r, x, y)] = true


## Rows and columns come and go at the right and the bottom, and the outer wall moves along.
func resize(room: String, side: int) -> void:
	var was: int = sizes[room]
	side = clampi(side, 1 if room != "O" else 3, LARGEST)
	if side == was:
		return
	var r := ROOMS.find(room)
	var kept := {}
	for y in side:
		for x in side:
			# The last row and column of the old room stay the last.
			var from := Vector3i(r, was - 1 if x == side - 1 else x if x < was - 1 else -1, was - 1 if y == side - 1 else y if y < was - 1 else -1)
			var edge_x := x == side - 1 and side > 1
			var edge_y := y == side - 1 and side > 1
			if from.y < 0 and edge_y or from.z < 0 and edge_x:
				kept[Vector3i(r, x, y)] = true
			elif from.y >= 0 and from.z >= 0 and walls.has(from):
				kept[Vector3i(r, x, y)] = true
	for cell: Vector3i in walls.keys():
		if cell.x == r:
			walls.erase(cell)
	walls.merge(kept)
	sizes[room] = side
	for cell: Vector3i in goals.keys():
		if cell.x == r and (cell.y >= side or cell.z >= side or walls.has(cell)):
			goals.erase(cell)
	for thing: Thing in things.duplicate():
		if thing.at.x == r and (thing.at.y >= side or thing.at.z >= side or walls.has(thing.at)):
			_take(thing)


func thing_at(cell: Vector3i) -> Thing:
	for thing in things:
		if thing.at == cell:
			return thing
	return null


## Put something down in place of what stands there. A second box with the same room in it
## is a twin of the first.
func put(kind: String, cell: Vector3i, room := "") -> void:
	clear(cell, false)
	var thing := Thing.new()
	thing.kind = kind
	thing.room = room
	thing.at = cell
	if kind == "room":
		if not sizes.has(room):
			add_room(room, 5)
		if _real(room):
			thing.kind = "twin"
	things.push_back(thing)


## Empty a cell down to its floor. A goal under a box may stay.
func clear(cell: Vector3i, goal := true) -> void:
	walls.erase(cell)
	if goal:
		goals.erase(cell)
	var thing := thing_at(cell)
	if thing:
		_take(thing)


## When the first of several boxes with one room goes, a twin takes its place.
func _take(thing: Thing) -> void:
	things.erase(thing)
	if thing.kind == "room":
		for other in things:
			if other.kind == "twin" and other.room == thing.room:
				other.kind = "room"
				return


func _real(room: String) -> Thing:
	for thing in things:
		if thing.kind == "room" and thing.room == room:
			return thing
	return null


## Forget the rooms nothing leads to.
func tidy() -> void:
	for room: String in sizes.keys():
		if room == "O" or things.any(func(t: Thing) -> bool: return t.room == room or t.bottom == room):
			continue
		var r := ROOMS.find(room)
		sizes.erase(room)
		for cell: Vector3i in walls.keys() + goals.keys():
			if cell.x == r:
				walls.erase(cell)
				goals.erase(cell)
		for thing: Thing in things.duplicate():
			if thing.at.x == r:
				_take(thing)
		tidy()
		return


# ---- as text --------------------------------------------------------------------

func to_text(id: String) -> String:
	var names := {}  # thing -> its letter
	var free := GLYPHS
	var lines := PackedStringArray()
	for thing in things:
		match thing.kind:
			"player": names[thing] = "p"
			"block": names[thing] = "z" if thing.eyes else "y"
			"stubborn": names[thing] = "w"
			"room":
				names[thing] = thing.room
				if thing.bottom != "":
					lines.push_back("eps %s %s" % [thing.room, thing.bottom])
			_:
				names[thing] = free[0]
				free = free.substr(1)
				lines.push_back("%s %s %s" % ["inf" if thing.kind == "endless" else "twin", names[thing], thing.room])
	for thing in things:
		if thing.kind in ["room", "twin"]:
			for mark in ["flip", "eyes", "player"]:
				if thing.get(mark):
					lines.push_back("%s %s" % [mark, names[thing]])
	for rule: String in rules:
		lines.push_back("rule " + rule)
	var over := PackedStringArray()
	for r in ROOMS.length():
		if not sizes.has(ROOMS[r]):
			continue
		lines.push_back("room " + ROOMS[r])
		for y: int in sizes[ROOMS[r]]:
			var row := ""
			for x: int in sizes[ROOMS[r]]:
				var cell := Vector3i(r, x, y)
				var thing := thing_at(cell)
				row += names[thing] if thing else "#" if walls.has(cell) else goals.get(cell, ".")
				if thing and goals.has(cell):
					over.push_back("over %s %d %d %s" % [ROOMS[r], x, y, goals[cell]])
			lines.push_back(row)
	return "level %s\ntitle %s\n%s\n" % [id, title, "\n".join(lines + over)]


## Only for text that `trouble_in` has passed.
static func from_text(text: String) -> Draft:
	var level := LevelFile.parse(text)[0]
	var d := Draft.new()
	d.title = level.title
	d.rules = level.rules.duplicate()
	for room: Dictionary in level.rooms:
		d.sizes[room.name] = room.rows.size()
	for room: Dictionary in level.rooms:
		var r := ROOMS.find(room.name)
		for y in room.rows.size():
			for x in room.rows.size():
				var c: String = room.rows[y][x]
				var cell := Vector3i(r, x, y)
				if c == "#":
					d.walls[cell] = true
				elif c in ["@", "*"]:
					d.goals[cell] = c
				elif c != ".":
					var thing := Thing.new()
					thing.at = cell
					thing.kind = {"p": "player", "y": "block", "z": "block", "w": "stubborn"}.get(c, "room")
					thing.eyes = c == "z" or level.marks.eyes.has(c)
					thing.flip = level.marks.flip.has(c)
					thing.player = level.marks.player.has(c)
					if thing.kind == "room":
						thing.room = c
						if level.decls.has(c):
							var said: Array = level.decls[c]
							if said[0] == "eps":
								thing.bottom = said[1]
							else:
								thing.kind = "endless" if said[0] == "inf" else "twin"
								thing.room = said[1]
					d.things.push_back(thing)
	for over: Array in level.over:
		d.goals[Vector3i(ROOMS.find(over[0]), over[1], over[2])] = over[3]
	return d


## What keeps it from being played, or "".
func trouble() -> String:
	var players := things.filter(func(t: Thing) -> bool: return t.kind == "player" or t.player).size()
	if players == 0:
		return "Put yourself in it somewhere."
	if players > 2:
		return "There can be two of you at most."
	if goals.is_empty():
		return "Mark at least one place to fill."
	if things.size() > MOST_BOXES:
		return "That is more than %d boxes." % MOST_BOXES
	for thing in things:
		for room: String in [thing.room, thing.bottom]:
			if room != "" and not sizes.has(room):
				return "A box leads to a room that is not there."
		if thing.kind in ["twin", "endless"] and not _real(thing.room):
			return "Box %s is only there as a twin or an endless box. Put in the box itself too." % thing.room
	if LevelFile.build(LevelFile.parse(to_text("x"))[0]).is_solved():
		return "It is solved before it begins. Move something off its place."
	return ""


## The same for text from outside, which may hold anything at all.
static func trouble_in(text: String) -> String:
	const BROKEN := "That puzzle is damaged. Copy the whole of it and try again."
	if text.length() > LONGEST_TEXT:
		return BROKEN
	var rooms := {}
	var names := {}  # what each letter in the rooms may stand for
	var room := ""
	var seen := {}
	for c in ".#@*pyzw":
		names[c] = true
	var lines := Array(text.split("\n", false)).map(func(line: String) -> String: return line.strip_edges()).filter(func(line: String) -> bool: return line != "")
	for i in lines.size():
		var word: PackedStringArray = lines[i].split(" ", false)
		var key := word[0]
		if (i == 0) != (key == "level"):
			return BROKEN
		match key:
			"level":
				if word.size() != 2 or word[1].length() > 24:
					return BROKEN
			"title":
				if lines[i].length() > LONGEST_TITLE + 6:
					return BROKEN
			"room":
				if word.size() != 2 or word[1].length() != 1 or not ROOMS.contains(word[1]) or rooms.has(word[1]):
					return BROKEN
				room = word[1]
				rooms[room] = []
				names[room] = true
			"twin", "inf":
				if word.size() != 3 or word[1].length() != 1 or not GLYPHS.contains(word[1]) or word[2].length() != 1 or names.has(word[1]):
					return BROKEN
				names[word[1]] = word[2]
			"eps":
				if word.size() != 3 or word[1].length() != 1 or not ROOMS.contains(word[1]) or word[2].length() != 1:
					return BROKEN
				seen["eps " + word[1]] = word[2]
			"flip", "eyes", "player":
				if word.size() != 2 or word[1].length() != 1:
					return BROKEN
			"rule":
				if word.size() != 2 or not Catalog.HOUSE_RULES.has(word[1]):
					return BROKEN
			"over":
				if word.size() != 5 or not rooms.has(word[1]) or not word[2].is_valid_int() or not word[3].is_valid_int() or not word[4] in ["@", "*"]:
					return BROKEN
				var side: int = rooms[word[1]].size()
				if int(word[2]) < 0 or int(word[3]) < 0 or int(word[2]) >= side or int(word[3]) >= side:
					return BROKEN
			"solution":
				if word.size() != 2 or word[1].length() > LONGEST_SOLUTION:
					return BROKEN
				for c in word[1]:
					if not Puzzle.DIR_NAMES.contains(c):
						return BROKEN
			_:
				if word.size() != 1 or room == "":
					return BROKEN
				rooms[room].push_back(key)
	if rooms.is_empty() or rooms.keys()[0] != "O":
		return BROKEN
	for c: String in names:
		if names[c] is String and not rooms.has(names[c]):
			return BROKEN
	var placed := {}
	for r: String in rooms:
		if rooms[r].is_empty() or rooms[r].size() > LARGEST or seen.has("eps " + r) and not rooms.has(seen["eps " + r]):
			return BROKEN
		for row: String in rooms[r]:
			if row.length() != rooms[r].size():
				return BROKEN
			for c in row:
				if not names.has(c) or not ".#@*pyzw".contains(c) and placed.has(c):
					return BROKEN
				placed[c] = true
	return from_text(text).trouble()


# ---- to pass on -----------------------------------------------------------------

## One word that survives being sent through a chat: no spaces, and none of the signs that
## turn into bold or italics on the way.
static func pack(text: String) -> String:
	var raw := text.to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE)
	return STAMP + Marshalls.raw_to_base64(raw).replace("=", "") + "." + text.md5_text().left(6)


## The level text in something that was pasted, or "" when there is none.
static func unpack(pasted: String) -> String:
	var form := RegEx.create_from_string("TB1\\.([A-Za-z0-9+/]+)\\.([0-9a-f]{6})")
	var found := form.search(pasted.left(LONGEST_TEXT * 4))
	if found == null:
		return ""
	var code := found.get_string(1)
	while code.length() % 4:
		code += "="
	var raw := Marshalls.base64_to_raw(code)
	if raw.is_empty():
		return ""
	var text := raw.decompress_dynamic(LONGEST_TEXT, FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8()
	return text if text.md5_text().left(6) == found.get_string(2) else ""
