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
				level = {"id": word[1], "rooms": [], "decls": {}, "marks": {"flip": [], "eyes": [], "player": []}, "rules": [], "over": [], "side": false, "tough": false, "style": "", "title": "", "solution": ""}
				out.push_back(level)
			"room":
				level.rooms.push_back({"name": word[1], "rows": []})
			"twin", "inf", "eps":
				level.decls[word[1]] = [word[0], word[2], int(word[3]) if word.size() > 3 else 1]
			"flip", "eyes", "player":
				level.marks[word[0]].push_back(word[1])
			"rule":
				level.rules.push_back(word[1])
			"style":
				level.style = word[1]
			"title":
				level.title = line.substr(6).strip_edges()
			"side":
				level.side = true
				level.tough = word.size() > 1 and word[1] == "tough"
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
	var players := 0
	for r in level.rooms.size():
		var rows: Array = level.rooms[r].rows
		p.rooms[r].area = _area(rows)
		for y in rows.size():
			for x in rows.size():
				var c: String = rows[y][x]
				var at := Vector3i(r, x, y)
				match c:
					".": pass
					"#", "=": p.rooms[r].walls[y * rows.size() + x] = 1
					"p":
						found.insert(players, [Puzzle.Kind.PLAYER, c, at, -1, -1])
						players += 1
					"y", "z": found.push_back([Puzzle.Kind.CRATE, c, at, -1, -1])
					"w": found.push_back([Puzzle.Kind.WALL, c, at, -1, -1])
					"@", "*": _add_goal(p, r, x, y, c)
					_:
						if level.decls.has(c):
							var ref: int = index[level.decls[c][1]]
							match level.decls[c][0]:
								"twin": found.push_back([Puzzle.Kind.TWIN, c, at, ref, -1])
								"inf": found.push_back([Puzzle.Kind.INF, c, at, -1, ref])
								"eps": found.push_back([Puzzle.Kind.EPS, c, at, index[c], ref])
						else:
							found.push_back([Puzzle.Kind.ROOM, c, at, index[c], -1])
	for over in level.over:
		_add_goal(p, index[over[0]], over[1], over[2], over[3])
	p.enter_first = level.rules.has("enterfirst")
	p.extrude = level.rules.has("extrude")
	p.inner_push = level.rules.has("innerpush")
	var minds := 0
	for f in found:
		var b := p.add_box(f[0], f[1], f[2], f[3], f[4])
		var box := p.boxes[b]
		var mind: bool = box.kind == Puzzle.Kind.PLAYER or level.marks.player.has(box.name)
		box.eyes = mind or box.name in ["z", "w"] or level.marks.eyes.has(box.name)
		if box.kind in [Puzzle.Kind.INF, Puzzle.Kind.EPS]:
			box.degree = level.decls[box.name][2]
		if level.marks.flip.has(box.name) and box.turns():
			p.flips |= 1 << b
		if mind and minds < 2:
			p.who[minds] = b
			minds += 1
	p.finish_setup()
	return p


## The room without the padding that makes a long one square.
static func _area(rows: Array) -> Rect2i:
	var out := Rect2i()
	for y in rows.size():
		for x in rows.size():
			if rows[y][x] != "=":
				var cell := Rect2i(x, y, 1, 1)
				out = out.merge(cell) if out.has_area() else cell
	return out


static func _add_goal(p: Puzzle, r: int, x: int, y: int, type: String) -> void:
	var goal := Puzzle.Goal.new()
	goal.cell = Vector2i(x, y)
	goal.type = type
	p.rooms[r].goals.push_back(goal)
