class_name LevelFile
extends RefCounted
## Reads levels/*.txt. The format is described in docs/LEVELS.md.


static func load_all(path: String) -> Array[Dictionary]:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Level file is missing or empty: " + path)
	return parse(text)


## Split a file into level records. Building the Puzzle waits until it is needed.
static func parse(text: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var level: Dictionary
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line.is_empty() or line.begins_with(";"):
			continue
		var word := line.split(" ", false)
		match word[0]:
			"level":
				level = {"id": word[1], "rooms": [], "decls": {}, "heavy": [], "over": [], "side": false, "solution": ""}
				out.push_back(level)
			"room":
				level.rooms.push_back({"name": word[1], "rows": []})
			"twin", "inf", "eps":
				level.decls[word[1]] = [word[0], word[2]]
			"heavy":
				level.heavy.push_back(word[1])
			"side":
				level.side = true
			"over":
				level.over.push_back([word[1], int(word[2]), int(word[3]), word[4]])
			"solution":
				level.solution = word[1]
			_:
				level.rooms.back().rows.push_back(line)
	return out


static func build(level: Dictionary) -> Puzzle:
	var p := Puzzle.new()
	p.id = level.id
	p.solution = level.solution
	var index := {}
	for room in level.rooms:
		index[room.name] = p.add_room(room.name, room.rows.size())
	var found: Array = []
	for r in level.rooms.size():
		var rows: Array = level.rooms[r].rows
		for y in rows.size():
			for x in rows.size():
				var c: String = rows[y][x]
				var at := Vector3i(r, x, y)
				match c:
					".": pass
					"#": p.rooms[r].walls[y * rows.size() + x] = 1
					"p": found.push_front([Puzzle.Kind.PLAYER, c, at, -1, -1])
					"y": found.push_back([Puzzle.Kind.CRATE, c, at, -1, -1])
					"g": found.push_back([Puzzle.Kind.GREEN, c, at, -1, -1])
					"@", "*", "%", "a", "b", "c", "d", "e", "f": _add_goal(p, r, x, y, c)
					_:
						if level.decls.has(c):
							var ref: int = index[level.decls[c][1]]
							match level.decls[c][0]:
								"twin": found.push_back([Puzzle.Kind.TWIN, c, at, ref, -1])
								"inf": found.push_back([Puzzle.Kind.INF, c, at, ref, ref])
								"eps": found.push_back([Puzzle.Kind.EPS, c, at, index[c], ref])
						else:
							found.push_back([Puzzle.Kind.ROOM, c, at, index[c], -1])
	for over in level.over:
		_add_goal(p, index[over[0]], over[1], over[2], over[3])
	for f in found:
		var b := p.add_box(f[0], f[1], f[2], f[3], f[4])
		p.boxes[b].heavy = f[0] == Puzzle.Kind.ROOM and level.heavy.has(f[1])
	p.finish_setup()
	return p


static func _add_goal(p: Puzzle, r: int, x: int, y: int, type: String) -> void:
	var goal := Puzzle.Goal.new()
	goal.cell = Vector2i(x, y)
	goal.type = type.to_upper()
	p.rooms[r].goals.push_back(goal)
